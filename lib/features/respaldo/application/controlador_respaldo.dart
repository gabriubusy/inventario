import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:inventario/core/huella_clave.dart';
import 'package:inventario/features/configuracion/domain/ajustes_respaldo.dart';
import 'package:inventario/features/configuracion/domain/almacen_ajustes_respaldo.dart';
import 'package:inventario/features/respaldo/domain/archivo_respaldo.dart';
import 'package:inventario/features/respaldo/domain/gestor_respaldos.dart';
import 'package:inventario/features/respaldo/domain/resultado_respaldo.dart';

/// Backups: when the last one was, where they go, making one (by hand or on
/// its own), the home reminder and preparing a restore.
class ControladorRespaldo extends ChangeNotifier {
  ControladorRespaldo(
    this._gestor,
    this._almacen, {
    this._ahora = DateTime.now,
    this._cadaCuanto = const Duration(hours: 1),
  });

  /// Names the backups made on their own, so only those are ever pruned.
  static const prefijoAutomatico = 'automatico';

  /// How many automatic backups are kept; the oldest go first.
  static const copiasAutomaticas = 10;

  /// Shorter than this is too easy to guess for a file that can be copied.
  static const largoMinimoContrasena = 8;

  final GestorRespaldos _gestor;
  final AlmacenAjustesRespaldo _almacen;
  final DateTime Function() _ahora;
  final Duration _cadaCuanto;
  AjustesRespaldo _ajustes = const AjustesRespaldo();
  String? _predeterminada;
  Timer? _reloj;
  var _cargado = false;
  var _respaldando = false;

  /// Only ever in memory: after a restart it has to be typed again.
  String? _contrasena;

  /// The last automatic backup found no folder to write to.
  var _fallo = false;

  /// The last copy to the extra folder could not be written.
  var _falloExtra = false;

  bool get falloCopiaExtra => _falloExtra;

  bool get protegido => _ajustes.protegido;

  /// Backups are protected but this session does not know the password yet,
  /// so none can be made.
  bool get faltaContrasena => protegido && _contrasena == null;

  /// The home notice asks for the password so automatic backups go on.
  bool get hayQuePedirContrasena =>
      _cargado && disponible && _ajustes.automatico && faltaContrasena;

  AjustesRespaldo get ajustes => _ajustes;
  bool get disponible => _gestor.disponible;

  /// Where backups go when the user never picked a folder.
  String? get carpetaPredeterminada => _predeterminada;

  /// The home reminder shows; never before the settings are read. With
  /// automatic backups it only shows when one could not be made.
  bool get hayQueRecordar =>
      _cargado &&
      disponible &&
      _ajustes.hayQueRecordar(_ahora()) &&
      (!_ajustes.automatico || _fallo);

  int? get diasSinRespaldo => _ajustes.diasSinRespaldo(_ahora());

  Future<void> cargar() async {
    _ajustes = await _almacen.leer();
    _predeterminada = await _gestor.carpetaPredeterminada();
    _cargado = true;
    notifyListeners();
  }

  /// Checks now and then every hour, so an app left open for days still
  /// backs itself up.
  Future<void> iniciarAutomatico() async {
    _reloj?.cancel();
    _reloj = Timer.periodic(_cadaCuanto, (_) => unawaited(respaldarSiToca()));
    await respaldarSiToca();
  }

  /// Makes a backup if automatic ones are on and the days are up: into the
  /// chosen folder, else the default one. Null when none was due.
  Future<ResultadoRespaldo?> respaldarSiToca() async {
    if (!_cargado ||
        !disponible ||
        _respaldando ||
        !_ajustes.automatico ||
        faltaContrasena ||
        !_ajustes.hayQueRespaldar(_ahora())) {
      return null;
    }
    _respaldando = true;
    try {
      final destinos = <String>{?_ajustes.carpeta, ?_predeterminada};
      ResultadoRespaldo? ultimo;
      for (final destino in destinos) {
        final resultado = await _gestor.respaldar(
          destino,
          fecha: _ahora(),
          prefijo: prefijoAutomatico,
          contrasena: _contrasena,
        );
        ultimo = resultado;
        if (resultado is! RespaldoGuardado) continue;
        _fallo = false;
        await _guardar(
          _ajustes.copyWith(
            carpeta: _ajustes.carpeta ?? destino,
            ultimo: _ahora(),
          ),
        );
        await _gestor.quitarSobrantes(
          destino,
          prefijo: prefijoAutomatico,
          conservar: copiasAutomaticas,
        );
        await _copiarExtra(resultado.ruta, automatico: true);
        return resultado;
      }
      _fallo = true;
      notifyListeners();
      return ultimo;
    } finally {
      _respaldando = false;
    }
  }

  /// Into [carpeta], or the saved folder; that folder is remembered.
  Future<ResultadoRespaldo> respaldar({String? carpeta}) async {
    final destino = carpeta ?? _ajustes.carpeta ?? _predeterminada;
    if (destino == null) return const CarpetaNoDisponible('');
    if (faltaContrasena) return const RespaldoPideContrasena();
    final resultado = await _gestor.respaldar(
      destino,
      fecha: _ahora(),
      contrasena: _contrasena,
    );
    if (resultado is RespaldoGuardado) {
      _fallo = false;
      await _guardar(_ajustes.copyWith(carpeta: destino, ultimo: _ahora()));
      await _copiarExtra(resultado.ruta, automatico: false);
    }
    return resultado;
  }

  Future<void> cambiarCarpeta(String carpeta) =>
      _guardar(_ajustes.copyWith(carpeta: carpeta));

  Future<void> cambiarCarpetaExtra(String carpeta) {
    _falloExtra = false;
    return _guardar(_ajustes.copyWith(carpetaExtra: carpeta));
  }

  Future<void> quitarCarpetaExtra() {
    _falloExtra = false;
    return _guardar(_ajustes.copyWith(sinCarpetaExtra: true));
  }

  Future<void> cambiarDias(int dias) =>
      _guardar(_ajustes.copyWith(diasRecordatorio: dias));

  Future<void> cambiarAutomatico({required bool activado}) async {
    await _guardar(_ajustes.copyWith(automatico: activado));
    if (activado) unawaited(respaldarSiToca());
  }

  /// Protects the next backups; only the print is kept, the password stays in
  /// memory for this session.
  Future<void> activarProteccion(String contrasena) async {
    final huella = await HuellaClave.crear(contrasena);
    await _guardar(_ajustes.copyWith(huellaContrasena: huella));
    _contrasena = contrasena;
    notifyListeners();
    unawaited(respaldarSiToca());
  }

  Future<void> quitarProteccion() async {
    _contrasena = null;
    await _guardar(_ajustes.copyWith(sinContrasena: true));
  }

  /// After a restart: checks the password against the print and, if right,
  /// keeps it for this session.
  Future<bool> introducirContrasena(String contrasena) async {
    final huella = _ajustes.huellaContrasena;
    if (huella == null || !await HuellaClave.coincide(contrasena, huella)) {
      return false;
    }
    _contrasena = contrasena;
    notifyListeners();
    unawaited(respaldarSiToca());
    return true;
  }

  /// "Mañana": hides the reminder for the rest of today.
  Future<void> posponer() {
    final hoy = _ahora();
    return _guardar(
      _ajustes.copyWith(pospuestoHasta: DateTime(hoy.year, hoy.month, hoy.day)),
    );
  }

  Future<List<ArchivoRespaldo>> respaldosGuardados() async {
    final carpeta = _ajustes.carpeta ?? _predeterminada;
    return carpeta == null ? const [] : _gestor.enCarpeta(carpeta);
  }

  Future<bool> estaProtegido(String archivo) => _gestor.estaProtegido(archivo);

  /// [contrasena] opens a protected [archivo]; the copy of what there is now
  /// is protected with the backups' own password.
  Future<ResultadoRespaldo> prepararRestauracion(
    String archivo, {
    String? contrasena,
  }) {
    if (faltaContrasena) {
      return Future.value(const RespaldoPideContrasena());
    }
    return _gestor.prepararRestauracion(
      archivo,
      fecha: _ahora(),
      contrasena: contrasena,
      contrasenaCopia: _contrasena,
    );
  }

  void cerrarApp() => _gestor.cerrarApp();

  /// The same file also goes to the extra folder, if there is one; the
  /// main backup stays valid whatever happens there.
  Future<void> _copiarExtra(String ruta, {required bool automatico}) async {
    final extra = _ajustes.carpetaExtra;
    if (extra == null) return;
    final copiado = await _gestor.copiarA(ruta, extra);
    _falloExtra = !copiado;
    if (copiado && automatico) {
      await _gestor.quitarSobrantes(
        extra,
        prefijo: prefijoAutomatico,
        conservar: copiasAutomaticas,
      );
    }
    notifyListeners();
  }

  Future<void> _guardar(AjustesRespaldo ajustes) async {
    await _almacen.guardar(ajustes);
    _ajustes = ajustes;
    notifyListeners();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }
}
