import 'package:flutter/foundation.dart';
import 'package:inventario/core/huella_clave.dart';
import 'package:inventario/features/boveda/application/estado_acceso_boveda.dart';
import 'package:inventario/features/boveda/domain/almacen_clave_boveda.dart';
import 'package:inventario/features/boveda/domain/clave_boveda.dart';

/// The vault's own password: set on the first visit, asked again on every
/// one after, with a wait that grows after wrong ones.
class ControladorAccesoBoveda extends ChangeNotifier {
  ControladorAccesoBoveda(this._almacen, {DateTime Function()? ahora})
    : _ahora = ahora ?? DateTime.now;

  /// Wrong passwords that cost nothing: a slip is usually the first or second.
  static const _fallosLibres = 2;

  /// What each further wrong password waits, the last one from then on.
  static const _esperas = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  final AlmacenClaveBoveda _almacen;
  final DateTime Function() _ahora;
  EstadoAccesoBoveda _estado = const AccesoBovedaSinLeer();
  String? _huella;
  var _fallos = 0;
  DateTime? _esperaHasta;

  EstadoAccesoBoveda get estado => _estado;

  /// How long until another attempt is taken; zero while nothing waits.
  Duration get esperaRestante {
    final hasta = _esperaHasta;
    if (hasta == null) return Duration.zero;
    final falta = hasta.difference(_ahora());
    return falta.isNegative ? Duration.zero : falta;
  }

  /// Reads whether a password exists; locks the vault either way.
  Future<void> cargar() async {
    _huella = await _almacen.leerHuella();
    _cambiar(
      _huella == null ? const BovedaSinClave() : const BovedaBloqueada(),
    );
  }

  /// Sets the first password and goes in.
  Future<void> crearClave(ClaveBoveda clave) async {
    if (_huella != null) return;
    final huella = await HuellaClave.crear(clave.digitos);
    await _almacen.guardarHuella(huella);
    _huella = huella;
    _cambiar(const BovedaDesbloqueada());
  }

  Future<void> entrar(ClaveBoveda clave) async {
    final huella = _huella;
    if (huella == null ||
        _estado is BovedaVerificando ||
        esperaRestante > Duration.zero) {
      return;
    }
    _cambiar(const BovedaVerificando());
    final correcta = await HuellaClave.coincide(clave.digitos, huella);
    if (correcta) {
      _fallos = 0;
      _esperaHasta = null;
      _cambiar(const BovedaDesbloqueada());
      return;
    }
    _fallos++;
    final espera = _esperaTras(_fallos);
    _esperaHasta = espera == Duration.zero ? null : _ahora().add(espera);
    _cambiar(BovedaBloqueada(incorrecta: true, esperaHasta: _esperaHasta));
  }

  /// Sets a new password from the email-recovery flow, overwriting
  /// whatever huella existed (the code already proved who is asking), and
  /// unlocks at once like the first time.
  Future<void> fijarClaveSinActual(ClaveBoveda clave) async {
    final huella = await HuellaClave.crear(clave.digitos);
    await _almacen.guardarHuella(huella);
    _huella = huella;
    _fallos = 0;
    _esperaHasta = null;
    _cambiar(const BovedaDesbloqueada());
  }

  /// Locks again; the next visit asks for the password.
  void bloquear() {
    if (_huella == null) return;
    _cambiar(const BovedaBloqueada());
  }

  Duration _esperaTras(int fallos) {
    final paso = fallos - _fallosLibres - 1;
    if (paso < 0) return Duration.zero;
    return _esperas[paso < _esperas.length ? paso : _esperas.length - 1];
  }

  void _cambiar(EstadoAccesoBoveda estado) {
    _estado = estado;
    notifyListeners();
  }
}
