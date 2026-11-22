import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/clientes/domain/reducciones_credito.dart';
import 'package:inventario/features/clientes/domain/resumen_por_cobrar.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

void main() {
  final hoy = DateTime(2026, 11, 20);
  Venta venta(String id, {int credito = 1000, int diasParaVencer = 15}) =>
      Venta(
        id: id,
        fecha: DateTime(2026, 11, 1),
        total: credito,
        pagos: const [],
        clienteId: 'c1',
        credito: credito,
        vence: hoy.add(Duration(days: diasParaVencer)),
      );
  AbonoCliente abono(String ventaId, int monto) => AbonoCliente(
    clienteId: 'c1',
    ventaId: ventaId,
    fecha: hoy,
    medio: MedioPago.efectivoDolares,
    monto: monto,
    entregado: monto,
  );
  Movimiento linea({
    String id = '',
    TipoMovimiento tipo = TipoMovimiento.venta,
    String? ventaId,
    String? origenId,
    bool anulada = false,
    int? importe = 300,
  }) => Movimiento(
    id: id,
    fecha: hoy,
    tipo: tipo,
    productoId: 'p',
    producto: 'P',
    forma: FormaConteo.porKilo,
    marca: 'M',
    cantidad: 1000,
    importe: importe,
    ventaId: ventaId,
    origenId: origenId,
    anulada: anulada,
  );

  group('CuentaPorCobrar', () {
    test('owes the credit minus what was paid and taken off', () {
      final cuenta = CuentaPorCobrar(
        venta: venta('t1'),
        abonos: [abono('t1', 250)],
        reducido: 100,
      );
      expect(cuenta.abonado, 250);
      expect(cuenta.debe, 650);
    });

    test('never owes less than nothing', () {
      final cuenta = CuentaPorCobrar(
        venta: venta('t1'),
        abonos: const [],
        reducido: 5000,
      );
      expect(cuenta.debe, 0);
      expect(cuenta.estado(hoy), EstadoCobro.pagada);
    });

    test('is overdue, due soon or on time by its due date', () {
      EstadoCobro estado(int dias) => CuentaPorCobrar(
        venta: venta('t1', diasParaVencer: dias),
        abonos: const [],
      ).estado(hoy);
      expect(estado(-1), EstadoCobro.vencida);
      expect(estado(0), EstadoCobro.porVencer);
      expect(estado(7), EstadoCobro.porVencer);
      expect(estado(8), EstadoCobro.alDia);
    });
  });

  group('ResumenPorCobrar', () {
    test('adds what is owed, what is overdue and who owes', () {
      final resumen = ResumenPorCobrar.de([
        CuentaPorCobrar(
          venta: venta('t1', credito: 400, diasParaVencer: -2),
          abonos: const [],
        ),
        CuentaPorCobrar(venta: venta('t2', credito: 600), abonos: const []),
        CuentaPorCobrar(
          venta: venta('t3', credito: 100),
          abonos: [abono('t3', 100)],
        ),
      ], hoy);
      expect(resumen.debe, 1000);
      expect(resumen.vencido, 400);
      expect(resumen.vencidas, 1);
      expect(resumen.clientesConDeuda, 1);
    });
  });

  group('reduccionesPorVenta', () {
    test('adds cancelled lines and returns per ticket', () {
      final reducido = reduccionesPorVenta([
        linea(id: 'l1', ventaId: 't1', anulada: true, importe: 300),
        linea(id: 'l2', ventaId: 't1', importe: 500),
        linea(id: 'l3', ventaId: 't2', importe: 200),
        linea(
          id: 'd1',
          tipo: TipoMovimiento.devolucionCliente,
          origenId: 'l2',
          importe: 120,
        ),
        linea(id: 'sin', ventaId: 't3', anulada: true, importe: null),
      ]);
      expect(reducido, {'t1': 420});
    });
  });
}
