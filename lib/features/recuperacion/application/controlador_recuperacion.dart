import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:inventario/features/configuracion/application/controlador_negocio.dart';
import 'package:inventario/features/recuperacion/domain/enviador_correo.dart';
import 'package:inventario/features/recuperacion/domain/generador_codigo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_envio.dart';
import 'package:inventario/features/recuperacion/domain/resultado_pedir_codigo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_verificar_codigo.dart';
import 'package:inventario/features/recuperacion/domain/solicitud_codigo.dart';

/// The one recovery code shared by the login PIN and the vault's password:
/// ask for it, check it, nothing written to disk. Setting the new PIN or
/// password itself is each screen's own job once the code checks out.
class ControladorRecuperacion extends ChangeNotifier {
  ControladorRecuperacion(
    this._enviador,
    this._negocio, {
    DateTime Function()? ahora,
    this._azar,
  }) : _ahora = ahora ?? DateTime.now;

  /// Wrong codes that cost nothing, same idea as the PIN and vault waits.
  static const _fallosLibres = 2;
  static const _esperas = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  final EnviadorCorreo _enviador;
  final ControladorNegocio _negocio;
  final DateTime Function() _ahora;
  final Random? _azar;

  SolicitudCodigo? _solicitud;
  DateTime? _esperaHasta;

  /// How long until another wrong code is taken; zero while nothing waits.
  Duration get esperaRestante {
    final hasta = _esperaHasta;
    if (hasta == null) return Duration.zero;
    final falta = hasta.difference(_ahora());
    return falta.isNegative ? Duration.zero : falta;
  }

  /// How long until a code can be asked for again; zero once it is due.
  Duration get esperaParaReenviar {
    final solicitud = _solicitud;
    if (solicitud == null) return Duration.zero;
    final falta = solicitud.pedidoEl
        .add(SolicitudCodigo.reenvioMinimo)
        .difference(_ahora());
    return falta.isNegative ? Duration.zero : falta;
  }

  /// [correoDePrueba] lets Configuración try an address before saving it;
  /// with none, the shop's saved recovery email is used.
  Future<ResultadoPedirCodigo> pedirCodigo({String? correoDePrueba}) async {
    final correo = correoDePrueba ?? _negocio.datos.correoRecuperacion;
    if (correo.isEmpty) return const SinCorreoConfigurado();
    final espera = esperaParaReenviar;
    if (espera > Duration.zero) return EsperaParaReenviar(espera);
    if (!_enviador.configurado) return const EnvioNoConfigurado();
    final codigo = GeneradorCodigo.nuevo(azar: _azar);
    final envio = await _enviador.enviar(destino: correo, codigo: codigo);
    if (envio case CorreoNoEnviado(:final motivo)) return EnvioFallido(motivo);
    final ahora = _ahora();
    _solicitud = SolicitudCodigo(
      codigo: codigo,
      pedidoEl: ahora,
      expiraEl: ahora.add(SolicitudCodigo.duracion),
    );
    _esperaHasta = null;
    notifyListeners();
    return const CodigoEnviado();
  }

  ResultadoVerificarCodigo verificarCodigo(String codigo) {
    final solicitud = _solicitud;
    if (solicitud == null) return const SinCodigoPedido();
    if (esperaRestante > Duration.zero) {
      return DemasiadosIntentos(_esperaHasta);
    }
    if (solicitud.expirada(_ahora())) {
      _solicitud = null;
      notifyListeners();
      return const CodigoExpirado();
    }
    if (codigo == solicitud.codigo) {
      _solicitud = null;
      _esperaHasta = null;
      notifyListeners();
      return const CodigoCorrecto();
    }
    final conFallo = solicitud.conUnIntentoMas();
    if (conFallo.intentos >= SolicitudCodigo.maximoIntentos) {
      _solicitud = null;
      _esperaHasta = null;
      notifyListeners();
      return const DemasiadosIntentos(null);
    }
    _solicitud = conFallo;
    final espera = _esperaTras(conFallo.intentos);
    _esperaHasta = espera == Duration.zero ? null : _ahora().add(espera);
    notifyListeners();
    return espera == Duration.zero
        ? const CodigoIncorrecto()
        : DemasiadosIntentos(_esperaHasta);
  }

  Duration _esperaTras(int fallos) {
    final paso = fallos - _fallosLibres - 1;
    if (paso < 0) return Duration.zero;
    return _esperas[paso < _esperas.length ? paso : _esperas.length - 1];
  }

  /// Clears any code in flight; called on Esc or on leaving the screen.
  void reiniciar() {
    _solicitud = null;
    _esperaHasta = null;
    notifyListeners();
  }
}
