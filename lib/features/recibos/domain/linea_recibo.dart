import 'package:inventario/core/numeros.dart';
import 'package:inventario/core/unidad.dart';

/// One product of a receipt, already priced.
class LineaRecibo {
  const LineaRecibo({
    required this.producto,
    required this.marca,
    required this.unidad,
    required this.cantidad,
    this.piezas = 0,
    this.importe,
  });

  final String producto;
  final String marca;
  final UnidadBase unidad;

  /// Scaled by [unidad].
  final int cantidad;

  /// Whole pieces sold; 0 when sold by weight or volume.
  final int piezas;

  /// Dollar hundredths; null when the brand had no price.
  final int? importe;

  /// "1,200 kg", or "1 pieza · 4,200 kg" for whole pieces.
  String get textoCantidad {
    final peso = unidad.formatear(cantidad);
    return switch (piezas) {
      0 => peso,
      1 => '1 pieza · $peso',
      _ => '${formatDecimal(piezas, decimales: 0)} piezas · $peso',
    };
  }

  /// Dollar hundredths per base unit; null without an amount or quantity.
  int? get precioUnitario {
    final total = importe;
    if (total == null || cantidad <= 0) return null;
    return dividirRedondeando(total * unidad.fraccionesPorUnidad, cantidad);
  }

  @override
  bool operator ==(Object other) =>
      other is LineaRecibo &&
      other.producto == producto &&
      other.marca == marca &&
      other.unidad == unidad &&
      other.cantidad == cantidad &&
      other.piezas == piezas &&
      other.importe == importe;

  @override
  int get hashCode =>
      Object.hash(producto, marca, unidad, cantidad, piezas, importe);
}
