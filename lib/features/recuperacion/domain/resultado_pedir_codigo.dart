/// What came of asking for a new recovery code.
sealed class ResultadoPedirCodigo {
  const ResultadoPedirCodigo();
}

class CodigoEnviado extends ResultadoPedirCodigo {
  const CodigoEnviado();
}

/// No recovery email is saved in Configuración.
class SinCorreoConfigurado extends ResultadoPedirCodigo {
  const SinCorreoConfigurado();
}

/// Less than a minute since the last one; [restante] is how much is left.
class EsperaParaReenviar extends ResultadoPedirCodigo {
  const EsperaParaReenviar(this.restante);

  final Duration restante;
}

/// Compiled without `SMTP_USUARIO`/`SMTP_CLAVE`: sending was never set up
/// on this machine.
class EnvioNoConfigurado extends ResultadoPedirCodigo {
  const EnvioNoConfigurado();
}

/// The SMTP server refused the message or could not be reached; [motivo]
/// is what it said, so the screen can show where to look.
class EnvioFallido extends ResultadoPedirCodigo {
  const EnvioFallido(this.motivo);

  final String motivo;
}
