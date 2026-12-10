import 'package:inventario/core/texto.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

/// Whether [producto] already has a lot of [marca] from [proveedor].
bool productoTieneMarca(
  Producto producto, {
  required String proveedor,
  required String marca,
}) {
  final deQuien = normalizarParaBusqueda(proveedor);
  final cual = normalizarParaBusqueda(marca);
  return producto.lotes.any(
    (l) =>
        normalizarParaBusqueda(l.proveedor) == deQuien &&
        normalizarParaBusqueda(l.marca) == cual,
  );
}

/// [producto] with a new, empty lot for [marca] from [proveedor]; piezas,
/// cantidad, precio and costo start empty, to fill in later from Productos
/// (F4) or by receiving a pedido (F2). Null when that lot already exists.
Producto? conMarcaAgregada(
  Producto producto, {
  required String proveedor,
  required String marca,
}) {
  if (productoTieneMarca(producto, proveedor: proveedor, marca: marca)) {
    return null;
  }
  return producto.copyWith(
    lotes: [
      ...producto.lotes,
      LoteMarca(marca: marca, proveedor: proveedor, cantidad: 0),
    ],
  );
}
