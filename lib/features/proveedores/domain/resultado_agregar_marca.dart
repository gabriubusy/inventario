import 'package:inventario/features/productos/domain/producto.dart';

sealed class ResultadoAgregarMarca {
  const ResultadoAgregarMarca();
}

class MarcaAgregada extends ResultadoAgregarMarca {
  const MarcaAgregada(this.producto);

  final Producto producto;
}

/// That product already has a lot of this brand from this supplier.
class MarcaYaExiste extends ResultadoAgregarMarca {
  const MarcaYaExiste();
}
