sealed class ResultadoRecibo {
  const ResultadoRecibo();
}

/// The print dialog closed after printing or saving.
class ReciboImpreso extends ResultadoRecibo {
  const ReciboImpreso();
}

/// The print dialog was closed without printing or saving.
class ReciboCancelado extends ResultadoRecibo {
  const ReciboCancelado();
}

/// No sale, or none of its lines is left, to make a receipt from.
class ReciboSinVenta extends ResultadoRecibo {
  const ReciboSinVenta();
}
