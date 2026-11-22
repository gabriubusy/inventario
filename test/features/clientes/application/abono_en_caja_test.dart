import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/salidas/domain/credito_venta.dart';

import 'escenario_credito.dart';

void main() {
  final e = EscenarioCredito();
  late ControladorCaja caja;

  setUp(() async {
    await e.preparar();
    caja = ControladorCaja(
      RepositorioCajasEnMemoria(),
      e.ventas,
      movimientos: e.movimientos,
      clientes: e.clientes,
    );
    await caja.cargar();
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await e.salidas.cobrar(
      ticketDeDosLineas(),
      efectivo5,
      credito: CreditoVenta(
        clienteId: 'c1',
        vence: e.ahora.add(const Duration(days: 15)),
      ),
    );
    await caja.cargar();
  });

  tearDown(() {
    caja.dispose();
    e.liberar();
  });

  test('a credit sale puts only its initial payment in the till', () {
    expect(caja.saldosDe(caja.abierta!)[MedioPago.efectivoDolares], 2500);
  });

  test(
    'a customer payment enters the open till and the undo takes it out',
    () async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.pagoMovil,
        entregado: 88730,
      );
      final saldos = caja.saldosDe(caja.abierta!);
      expect(saldos[MedioPago.pagoMovil], 88730);
      expect(saldos[MedioPago.efectivoDolares], 2500);

      await e.clientes.deshacerAbono();
      expect(
        caja.saldosDe(caja.abierta!).containsKey(MedioPago.pagoMovil),
        isFalse,
      );
    },
  );
}
