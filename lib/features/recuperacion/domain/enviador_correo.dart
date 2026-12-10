import 'package:inventario/features/recuperacion/domain/resultado_envio.dart';

/// Sends the recovery code to an address; the real one goes over SMTP,
/// tests use an in-memory fake that never reaches the network.
abstract interface class EnviadorCorreo {
  /// False with no SMTP user and password compiled in (`--dart-define`):
  /// the feature stays in place, it just cannot send anything here.
  bool get configurado;

  /// [CorreoEnviado] once the SMTP server accepted the request to send; it
  /// says nothing about whether the message was actually read.
  Future<ResultadoEnvio> enviar({
    required String destino,
    required String codigo,
  });
}
