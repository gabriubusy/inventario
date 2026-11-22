import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';

void main() {
  test(
    'the till lists the opening, sales, customer payments and returns only',
    () {
      final deVentas = [
        for (final tipo in TipoMovimientoCaja.values)
          if (tipo.esDeVentas) tipo,
      ];
      expect(deVentas, [
        TipoMovimientoCaja.apertura,
        TipoMovimientoCaja.venta,
        TipoMovimientoCaja.abonoCliente,
        TipoMovimientoCaja.devolucion,
      ]);
    },
  );
}
