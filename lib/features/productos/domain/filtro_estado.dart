import 'package:inventario/features/productos/domain/estado_stock.dart';
import 'package:inventario/features/productos/domain/margen_de_lote.dart';
import 'package:inventario/features/productos/domain/producto.dart';

/// Quick filter of the products screen.
enum FiltroEstado {
  todos('Todos'),
  bajo('Stock bajo'),
  agotados('Agotados'),
  margenBajo('Margen bajo');

  const FiltroEstado(this.etiqueta);

  final String etiqueta;

  bool admite(Producto producto) => switch (this) {
    FiltroEstado.todos => true,
    FiltroEstado.bajo => producto.estado == EstadoStock.bajo,
    FiltroEstado.agotados => producto.estado == EstadoStock.agotado,
    FiltroEstado.margenBajo => esMargenBajo(margenMasBajo(producto)),
  };
}
