import 'package:inventario/core/listas.dart';
import 'package:inventario/features/compras/domain/linea_sugerida.dart';

/// The suggested lines for one supplier: they make one order.
class GrupoSugerido {
  const GrupoSugerido({
    required this.clave,
    this.proveedor = '',
    this.factura = '',
    required this.lineas,
  });

  /// Stable id of the group while it is edited (the supplier, normalised).
  final String clave;

  /// Empty for the group nobody supplies: the user picks one.
  final String proveedor;
  final String factura;
  final List<LineaSugerida> lineas;

  bool get sinProveedor => proveedor.trim().isEmpty;

  List<LineaSugerida> get incluidas => [
    for (final l in lineas)
      if (l.incluida) l,
  ];

  /// Dollar hundredths of the lines still in the order.
  int get subtotal => incluidas.fold(0, (suma, l) => suma + l.subtotal);

  GrupoSugerido copyWith({
    String? proveedor,
    String? factura,
    List<LineaSugerida>? lineas,
  }) => GrupoSugerido(
    clave: clave,
    proveedor: proveedor ?? this.proveedor,
    factura: factura ?? this.factura,
    lineas: lineas ?? this.lineas,
  );

  @override
  bool operator ==(Object other) =>
      other is GrupoSugerido &&
      other.clave == clave &&
      other.proveedor == proveedor &&
      other.factura == factura &&
      listasIguales(other.lineas, lineas);

  @override
  int get hashCode =>
      Object.hash(clave, proveedor, factura, Object.hashAll(lineas));
}
