/// What came of handing the message to the SMTP server.
sealed class ResultadoEnvio {
  const ResultadoEnvio();
}

class CorreoEnviado extends ResultadoEnvio {
  const CorreoEnviado();
}

/// [motivo] is what the server or the socket said, kept so the screen can
/// show it: without it, "no pudo enviar" leaves nowhere to look.
class CorreoNoEnviado extends ResultadoEnvio {
  const CorreoNoEnviado(this.motivo);

  final String motivo;
}
