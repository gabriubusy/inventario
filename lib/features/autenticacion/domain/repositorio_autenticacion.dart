import 'package:inventario/features/autenticacion/domain/pin.dart';
import 'package:inventario/features/autenticacion/domain/resultado_cambio_pin.dart';
import 'package:inventario/features/autenticacion/domain/resultado_inicio_sesion.dart';

/// The app has a single user, so only the PIN is checked.
abstract interface class RepositorioAutenticacion {
  Future<ResultadoInicioSesion> iniciarSesion({required Pin pin});

  /// Replaces the PIN only when [actual] is the right one.
  Future<ResultadoCambioPin> cambiarPin({
    required Pin actual,
    required Pin nuevo,
  });

  /// Sets a new PIN with no current one to check: only for the email
  /// recovery flow, which already proved who is asking with the code.
  Future<void> fijarPin(Pin nuevo);
}
