import 'package:inventario/features/compras/domain/compra.dart';

sealed class ResultadoPedidoSugerido {
  const ResultadoPedidoSugerido();
}

/// Every group with lines was registered as its own order.
class PedidosRegistrados extends ResultadoPedidoSugerido {
  const PedidosRegistrados(this.compras);

  final List<Compra> compras;
}

/// Something is missing; nothing was registered.
class PedidoIncompleto extends ResultadoPedidoSugerido {
  const PedidoIncompleto(this.motivo);

  final String motivo;
}

/// Nothing is ticked: there is no order to register.
class PedidoSinLineas extends ResultadoPedidoSugerido {
  const PedidoSinLineas();
}

/// Paid on the spot in bolívares without today's rate.
class PedidoSinTasa extends ResultadoPedidoSugerido {
  const PedidoSinTasa();
}

/// An order failed after others were registered; those stay registered.
class PedidosParciales extends ResultadoPedidoSugerido {
  const PedidosParciales(this.compras, this.motivo);

  final List<Compra> compras;
  final String motivo;
}
