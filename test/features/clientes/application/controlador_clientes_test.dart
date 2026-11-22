import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/resultado_abono.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';
import 'package:inventario/features/salidas/domain/credito_venta.dart';

import 'escenario_credito.dart';

void main() {
  final e = EscenarioCredito();

  setUp(() async {
    await e.preparar();
    await e.salidas.cobrar(
      ticketDeDosLineas(),
      efectivo5,
      credito: CreditoVenta(
        clienteId: 'c1',
        vence: e.ahora.add(const Duration(days: 15)),
      ),
    );
  });
  tearDown(e.liberar);

  group('customers', () {
    test('are kept sorted by name', () async {
      await e.clientes.crear(const DatosCliente(nombre: 'Carlos Mendoza'));
      expect(e.clientes.todos.map((c) => c.nombre), [
        'Abasto La Esquina',
        'Carlos Mendoza',
      ]);
    });

    test('a name repeats ignoring case and accents', () async {
      await e.clientes.crear(const DatosCliente(nombre: 'Doña Marisol'));
      final repetido = await e.clientes.crear(
        const DatosCliente(nombre: 'DONA MARISOL'),
      );
      expect(repetido, isA<NombreClienteRepetido>());
      expect(e.clientes.todos, hasLength(2));
    });

    test('editing keeps the id and refuses a name that is taken', () async {
      await e.clientes.crear(const DatosCliente(nombre: 'Carlos Mendoza'));
      final otro = e.clientes.todos.last;
      final choque = await e.clientes.actualizar(
        otro.id,
        const DatosCliente(nombre: 'abasto la esquina'),
      );
      expect(choque, isA<NombreClienteRepetido>());
      await e.clientes.actualizar(
        otro.id,
        const DatosCliente(nombre: 'Carlos M.', telefono: '0414-5551234'),
      );
      expect(e.clientes.buscar(otro.id)?.nombre, 'Carlos M.');
    });
  });

  group('payments', () {
    test('take part of the debt off in dollars', () async {
      final resultado = await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.zelle,
        entregado: 400,
        referencia: '004517',
      );
      expect(resultado, isA<AbonoRegistrado>());
      expect((resultado as AbonoRegistrado).debe, 790);
      expect(e.clientes.deudaDe('c1'), 790);
      final abono = e.clientes.abonos.single;
      expect(abono.referencia, '004517');
      expect(abono.tasa, isNull);
    });

    test('in bolívares convert at the rate of today, which is kept', () async {
      // Bs 887,30 is $1,00 at 887,30.
      final resultado = await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.pagoMovil,
        entregado: 88730,
      );
      expect((resultado as AbonoRegistrado).abono.monto, 100);
      expect(resultado.abono.entregado, 88730);
      expect(resultado.abono.tasa, 88730);
      expect(e.clientes.deudaDe('c1'), 1090);
    });

    test('never take off more than is owed', () async {
      final resultado = await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.efectivoDolares,
        entregado: 1191,
      );
      expect(resultado, isA<AbonoExcede>());
      expect((resultado as AbonoExcede).debe, 1190);
      expect(e.clientes.abonos, isEmpty);
    });

    test('paying the exact debt in Bs closes it despite rounding', () async {
      // $11,90 × 887,30 = Bs 10.558,87.
      final resultado = await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.transferencia,
        entregado: 1055887,
      );
      expect((resultado as AbonoRegistrado).debe, 0);
      expect(e.clientes.cuentas.single.debe, 0);
    });

    test('in bolívares need the rate of today', () async {
      e.tasa = null;
      final resultado = await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.pagoMovil,
        entregado: 88730,
      );
      expect(resultado, isA<AbonoSinTasa>());
      expect(e.clientes.abonos, isEmpty);
    });

    test('in dollars do not need the rate', () async {
      e.tasa = null;
      final resultado = await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.efectivoDolares,
        entregado: 100,
      );
      expect(resultado, isA<AbonoRegistrado>());
    });

    test('the last one can be taken back', () async {
      await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.efectivoDolares,
        entregado: 100,
      );
      expect(await e.clientes.deshacerAbono(), isTrue);
      expect(e.clientes.deudaDe('c1'), 1190);
      expect(await e.abonos.obtenerTodos(), isEmpty);
    });

    test('it cannot be taken back after a new credit sale', () async {
      await e.clientes.abonar(
        e.clientes.cuentas.single,
        medio: MedioPago.efectivoDolares,
        entregado: 100,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await e.salidas.cobrar(
        ticketDeDosLineas(),
        efectivo5,
        credito: CreditoVenta(clienteId: 'c1', vence: e.ahora),
      );
      expect(await e.clientes.deshacerAbono(), isFalse);
      expect(e.clientes.abonos, hasLength(1));
    });

    test('are listed newest first per customer', () async {
      final cuenta = e.clientes.cuentas.single;
      await e.clientes.abonar(
        cuenta,
        medio: MedioPago.efectivoDolares,
        entregado: 100,
      );
      await e.clientes.abonar(cuenta, medio: MedioPago.zelle, entregado: 200);
      expect(e.clientes.abonosDe('c1').map((a) => a.monto), [200, 100]);
      expect(e.clientes.abonosDeVenta(cuenta.venta.id), hasLength(2));
    });
  });
}
