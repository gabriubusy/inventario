import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/compras/domain/linea_compra.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

/// One product the restock suggests ordering, from one brand lot; the
/// amounts can be edited before the order is registered.
class LineaSugerida {
  const LineaSugerida({
    required this.producto,
    required this.lote,
    this.piezas = 0,
    required this.cantidad,
    required this.costo,
    this.incluida = true,
  });

  final Producto producto;

  /// The brand lot (and so the supplier) the order restocks.
  final LoteMarca lote;

  /// Whole pieces to order; 0 for products not counted in pieces.
  final int piezas;

  /// Scaled by the product's unit, like [LoteMarca.cantidad].
  final int cantidad;

  /// Dollar hundredths per kg, l or und; 0 while the lot has no cost.
  final int costo;

  /// False once the user leaves the line out of the order.
  final bool incluida;

  /// Cost × quantity, in dollar hundredths.
  int get subtotal => dividirRedondeando(
    costo * cantidad,
    producto.forma.unidad.fraccionesPorUnidad,
  );

  /// Ready to order: there is something to buy and a price for it.
  bool get completa => cantidad > 0 && costo > 0;

  LineaSugerida copyWith({
    int? piezas,
    int? cantidad,
    int? costo,
    bool? incluida,
  }) => LineaSugerida(
    producto: producto,
    lote: lote,
    piezas: piezas ?? this.piezas,
    cantidad: cantidad ?? this.cantidad,
    costo: costo ?? this.costo,
    incluida: incluida ?? this.incluida,
  );

  LineaCompra aLineaCompra() => LineaCompra(
    productoId: producto.id,
    producto: producto.nombre,
    forma: producto.forma,
    marca: lote.marca,
    piezas: piezas,
    cantidad: cantidad,
    costo: costo,
  );

  @override
  bool operator ==(Object other) =>
      other is LineaSugerida &&
      other.producto == producto &&
      other.lote == lote &&
      other.piezas == piezas &&
      other.cantidad == cantidad &&
      other.costo == costo &&
      other.incluida == incluida;

  @override
  int get hashCode =>
      Object.hash(producto, lote, piezas, cantidad, costo, incluida);
}
