/// Sends the recovery code to an address; the real one goes over SMTP,
/// tests use an in-memory fake that never reaches the network.
abstract interface class EnviadorCorreo {
  /// False with no SMTP user and password compiled in (`--dart-define`):
  /// the feature stays in place, it just cannot send anything here.
  bool get configurado;

  /// True once the SMTP server accepted the request to send; says nothing
  /// about whether the message was actually read.
  Future<bool> enviar({required String destino, required String codigo});
}
