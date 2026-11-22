import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recibos/data/almacen_formato_recibo_en_memoria.dart';
import 'package:inventario/features/recibos/domain/resultado_recibo.dart';
import 'package:inventario/features/salidas/domain/credito_venta.dart';
import 'package:inventario/features/salidas/domain/devolucion_cliente.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/resultado_anulacion.dart';
import 'package:inventario/features/salidas/domain/resultado_cobro.dart';
import 'package:inventario/features/salidas/domain/resultado_devolucion.dart';

import '../../recibos/escenario_recibos.dart' show ImpresorFalso;
import 'escenario_credito.dart';

void main() {
  final e = EscenarioCredito();
  late CreditoVenta credito;

  setUp(() async {
    await e.preparar();
    credito = CreditoVenta(
      clienteId: 'c1',
      vence: e.ahora.add(const Duration(days: 15)),
    );
  });
  tearDown(e.liberar);

  List<Movimiento> lineasVendidas() => [
    for (final m in e.movimientos.todos)
      if (m.tipo == TipoMovimiento.venta) m,
  ];

  test('what is not paid at the counter is owed by the customer', () async {
    final resultado = await e.salidas.cobrar(
      ticketDeDosLineas(),
      efectivo5,
      credito: credito,
    );
    expect(resultado, isA<VentaCobrada>());
    final venta = (await e.ventas.obtenerTodas()).single;
    expect(venta.total, 1690);
    expect(venta.credito, 1190);
    expect(venta.clienteId, 'c1');
    expect(venta.pagos, efectivo5);
    final cuenta = e.clientes.cuentas.single;
    expect(cuenta.debe, 1190);
    expect(e.clientes.deudaDe('c1'), 1190);
    expect(e.clientes.vencidoDe('c1'), 0);
  });

  test('it takes the goods out of the stock like any sale', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    expect(e.cantidadDe('p1'), 8000);
    expect(e.cantidadDe('p2'), 3500);
    expect(lineasVendidas(), hasLength(2));
    expect(lineasVendidas().every((m) => m.ventaId != null), isTrue);
  });

  test('with no initial payment the whole ticket is owed', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), const [], credito: credito);
    expect(e.clientes.deudaDe('c1'), 1690);
    expect(e.salidas.ultimoMedio, MedioPago.efectivoDolares);
  });

  test('it needs a customer that exists', () async {
    final resultado = await e.salidas.cobrar(
      ticketDeDosLineas(),
      efectivo5,
      credito: CreditoVenta(clienteId: 'nadie', vence: e.ahora),
    );
    expect(resultado, isA<CobroIncompleto>());
    expect(e.cantidadDe('p1'), 10000);
    expect(await e.ventas.obtenerTodas(), isEmpty);
  });

  test('paying the whole ticket leaves nothing to put on credit', () async {
    final resultado = await e.salidas.cobrar(ticketDeDosLineas(), const [
      PagoVenta(medio: MedioPago.efectivoDolares, monto: 1690),
    ], credito: credito);
    expect(resultado, isA<CobroIncompleto>());
  });

  test(
    'a payment in Bs counts at the sale\'s rate towards what is paid',
    () async {
      // Bs 4.436,50 at 887,30 is exactly $5,00.
      await e.salidas.cobrar(ticketDeDosLineas(), const [
        PagoVenta(medio: MedioPago.pagoMovil, monto: 443650),
      ], credito: credito);
      expect(e.clientes.deudaDe('c1'), 1190);
    },
  );

  test('undoing the sale takes the debt with it', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    expect(await e.salidas.deshacer(), isTrue);
    expect(e.clientes.cuentas, isEmpty);
    expect(e.cantidadDe('p1'), 10000);
  });

  test('a sale the customer already paid on cannot be undone', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    await e.clientes.abonar(
      e.clientes.cuentas.single,
      medio: MedioPago.efectivoDolares,
      entregado: 100,
    );
    expect(await e.salidas.deshacer(), isFalse);
    expect(e.clientes.cuentas, hasLength(1));
    expect(e.cantidadDe('p1'), 8000);
  });

  test('cancelling a line of a credit sale shrinks the debt', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    final molidaVendida = lineasVendidas().firstWhere(
      (m) => m.productoId == 'p1',
    );
    expect(await e.salidas.anular(molidaVendida), isA<VentaAnulada>());
    // $11,90 owed minus the $12,40 line: nothing left, never negative.
    expect(e.clientes.cuentas.single.debe, 0);
  });

  test('a customer that already paid blocks cancelling a line', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    await e.clientes.abonar(
      e.clientes.cuentas.single,
      medio: MedioPago.efectivoDolares,
      entregado: 100,
    );
    final resultado = await e.salidas.anular(lineasVendidas().first);
    expect(resultado, isA<AnulacionConAbonos>());
    expect(e.cantidadDe('p1'), 8000);
  });

  test('returns of a credit sale shrink the debt too', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    final jamonVendido = lineasVendidas().firstWhere(
      (m) => m.productoId == 'p2',
    );
    final resultado = await e.devoluciones.devolver(
      jamonVendido,
      cantidad: 500,
      destino: DestinoDevolucion.stock,
    );
    expect(resultado, isA<DevolucionRegistrada>());
    expect(e.clientes.cuentas.single.debe, 740);
  });

  test('a customer that already paid blocks returns', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    await e.clientes.abonar(
      e.clientes.cuentas.single,
      medio: MedioPago.efectivoDolares,
      entregado: 100,
    );
    final resultado = await e.devoluciones.devolver(
      lineasVendidas().first,
      cantidad: 500,
      destino: DestinoDevolucion.stock,
    );
    expect(resultado, isA<DevolucionConAbonos>());
  });

  test('its receipt says who owes and how much', () async {
    await e.salidas.cobrar(ticketDeDosLineas(), efectivo5, credito: credito);
    final impresor = ImpresorFalso();
    final recibos = ControladorRecibos(
      impresor: impresor,
      almacen: AlmacenFormatoReciboEnMemoria(),
      salidas: e.salidas,
      movimientos: e.movimientos,
      nombreCliente: (id) => e.clientes.buscar(id)?.nombre,
    );
    addTearDown(recibos.dispose);
    expect(await recibos.imprimirUltima(), isA<ReciboImpreso>());
    final recibo = impresor.impresos.single.$1;
    expect(recibo.cliente, 'Abasto La Esquina');
    expect(recibo.credito, 1190);
    expect(recibo.esACredito, isTrue);
  });

  test('an overdue credit sale shows as overdue', () async {
    await e.salidas.cobrar(
      ticketDeDosLineas(),
      efectivo5,
      credito: CreditoVenta(
        clienteId: 'c1',
        vence: e.ahora.subtract(const Duration(days: 3)),
      ),
    );
    expect(e.clientes.cuentas.single.estado(e.ahora), EstadoCobro.vencida);
    expect(e.clientes.vencidoDe('c1'), 1190);
  });
}
