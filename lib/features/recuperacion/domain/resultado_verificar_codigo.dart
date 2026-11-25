/// What came of checking a typed-in recovery code.
sealed class ResultadoVerificarCodigo {
  const ResultadoVerificarCodigo();
}

class CodigoCorrecto extends ResultadoVerificarCodigo {
  const CodigoCorrecto();
}

class CodigoIncorrecto extends ResultadoVerificarCodigo {
  const CodigoIncorrecto();
}

class CodigoExpirado extends ResultadoVerificarCodigo {
  const CodigoExpirado();
}

/// Checked before any code was ever requested.
class SinCodigoPedido extends ResultadoVerificarCodigo {
  const SinCodigoPedido();
}

/// Five wrong codes in a row; [esperaHasta] while a wait is running, null
/// once the code itself was thrown away and a new one must be requested.
class DemasiadosIntentos extends ResultadoVerificarCodigo {
  const DemasiadosIntentos(this.esperaHasta);

  final DateTime? esperaHasta;
}
