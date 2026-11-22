import 'package:inventario/features/clientes/domain/abono_cliente.dart';

sealed class ResultadoAbono {
  const ResultadoAbono();
}

class AbonoRegistrado extends ResultadoAbono {
  const AbonoRegistrado(this.abono, {required this.debe});

  final AbonoCliente abono;

  /// What the sale still owes after it, in dollar hundredths.
  final int debe;
}

/// Nothing to pay, or more than the sale owes.
class AbonoExcede extends ResultadoAbono {
  const AbonoExcede({required this.debe});

  final int debe;
}

/// A payment in bolívares needs today's rate.
class AbonoSinTasa extends ResultadoAbono {
  const AbonoSinTasa();
}
