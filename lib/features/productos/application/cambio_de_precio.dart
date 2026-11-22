import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/domain/datos_producto.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/productos/domain/resultado_guardar_producto.dart';

/// A brand's price changed by [CambiadorDePrecio], kept to undo it.
class CambioDePrecio {
  const CambioDePrecio({
    required this.anterior,
    required this.actual,
    required this.marca,
    required this.precio,
  });

  final Producto anterior;
  final Producto actual;
  final String marca;

  /// The new price in dollar hundredths.
  final int precio;
}

/// Changes the selling price of one brand of a product, and undoes it.
class CambiadorDePrecio {
  const CambiadorDePrecio(this._existencias);

  final ControladorExistencias _existencias;

  /// Null when the product or the brand is gone.
  Future<CambioDePrecio?> cambiar({
    required String productoId,
    required String marca,
    required String proveedor,
    required int precio,
  }) async {
    final anterior = _existencias.productos
        .where((p) => p.id == productoId)
        .firstOrNull;
    if (anterior == null) return null;
    var encontrado = false;
    final lotes = [
      for (final lote in anterior.lotes)
        if (lote.marca == marca && lote.proveedor == proveedor)
          () {
            encontrado = true;
            return lote.copyWith(precio: precio);
          }()
        else
          lote,
    ];
    if (!encontrado) return null;
    final datos = DatosProducto.desde(anterior);
    final resultado = await _existencias.actualizarProducto(
      productoId,
      DatosProducto(
        nombre: datos.nombre,
        categoria: datos.categoria,
        forma: datos.forma,
        minimo: datos.minimo,
        lotes: lotes,
        presentaciones: datos.presentaciones,
        imagenId: datos.imagenId,
        reglas: datos.reglas,
      ),
    );
    if (resultado is! ProductoGuardado) return null;
    return CambioDePrecio(
      anterior: anterior,
      actual: resultado.producto,
      marca: marca,
      precio: precio,
    );
  }

  /// Refused (false) when the product changed after the new price.
  Future<bool> deshacer(CambioDePrecio cambio) async {
    final actual = _existencias.productos
        .where((p) => p.id == cambio.actual.id)
        .firstOrNull;
    if (actual != cambio.actual) return false;
    final resultado = await _existencias.actualizarProducto(
      cambio.anterior.id,
      DatosProducto.desde(cambio.anterior),
    );
    return resultado is ProductoGuardado;
  }
}
