import 'package:inventario/core/texto.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/proveedores/domain/quitar_marca.dart';

/// True when, for some product, [proveedor] already brings [marcaNueva]
/// under a different lot than the one being renamed from [marcaVieja]:
/// renaming would then make two different lots look like the same one.
bool marcaNuevaChoca(
  List<Producto> productos, {
  required String proveedor,
  required String marcaVieja,
  required String marcaNueva,
}) {
  final deQuien = normalizarParaBusqueda(proveedor);
  final vieja = normalizarParaBusqueda(marcaVieja);
  final nueva = normalizarParaBusqueda(marcaNueva);
  if (vieja == nueva) return false;
  return productos.any(
    (p) => p.lotes.any(
      (l) =>
          normalizarParaBusqueda(l.proveedor) == deQuien &&
          normalizarParaBusqueda(l.marca) == nueva,
    ),
  );
}

/// Every product of [proveedor] that carries [marcaVieja], with that lot
/// renamed to [marcaNueva]; empty when no product has it. Check
/// [marcaNuevaChoca] first: this never merges two different lots.
List<CambioMarca> productosConMarcaRenombrada(
  List<Producto> productos, {
  required String proveedor,
  required String marcaVieja,
  required String marcaNueva,
}) {
  final deQuien = normalizarParaBusqueda(proveedor);
  final vieja = normalizarParaBusqueda(marcaVieja);
  return [
    for (final producto in productos)
      if (producto.lotes.any(
        (l) =>
            normalizarParaBusqueda(l.proveedor) == deQuien &&
            normalizarParaBusqueda(l.marca) == vieja,
      ))
        (
          antes: producto,
          despues: producto.copyWith(
            lotes: [
              for (final lote in producto.lotes)
                if (normalizarParaBusqueda(lote.proveedor) == deQuien &&
                    normalizarParaBusqueda(lote.marca) == vieja)
                  lote.copyWith(marca: marcaNueva)
                else
                  lote,
            ],
          ),
        ),
  ];
}
