import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';

/// A lot with stock and an expiry date, with the days left from today.
class LoteQueVence {
  const LoteQueVence({
    required this.producto,
    required this.indice,
    required this.lote,
    required this.vence,
    required this.dias,
  });

  final Producto producto;

  /// Position of [lote] in `producto.lotes`.
  final int indice;
  final LoteMarca lote;
  final DateTime vence;

  /// Whole days left; negative when already expired.
  final int dias;

  NivelVencimiento get nivel => NivelVencimiento.deDias(dias);
}
