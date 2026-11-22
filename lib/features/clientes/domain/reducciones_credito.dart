import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';

/// Per ticket, the dollar hundredths that cancelled sale lines and customer
/// returns took off it. Only credit sales use it, to shrink their debt.
Map<String, int> reduccionesPorVenta(Iterable<Movimiento> movimientos) {
  final ventaDeLinea = <String, String>{};
  for (final m in movimientos) {
    if (m.tipo == TipoMovimiento.venta && m.ventaId != null) {
      ventaDeLinea[m.id] = m.ventaId!;
    }
  }
  final reducido = <String, int>{};
  for (final m in movimientos) {
    final importe = m.importe;
    if (importe == null) continue;
    final ventaId = switch (m.tipo) {
      TipoMovimiento.venta when m.anulada => m.ventaId,
      TipoMovimiento.devolucionCliente => ventaDeLinea[m.origenId],
      _ => null,
    };
    if (ventaId != null) reducido[ventaId] = (reducido[ventaId] ?? 0) + importe;
  }
  return reducido;
}
