import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/caja/domain/caja.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/compras/domain/compra.dart';
import 'package:inventario/features/compras/domain/linea_compra.dart';
import 'package:inventario/features/compras/domain/pago.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/compensacion.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/devolucion_proveedor.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/motivo_devolucion.dart';
import 'package:inventario/features/gastos/domain/categoria_gasto.dart';
import 'package:inventario/features/gastos/domain/gasto.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

void main() {
  final abierta = DateTime(2026, 10, 27, 8);
  DateTime a(int hora) => DateTime(2026, 10, 27, hora);
  final caja = Caja(
    id: 'k1',
    abierta: abierta,
    fondoDolares: 2000,
    fondoBolivares: 500000,
  );

  Movimiento linea(String ventaId, {bool anulada = false}) => Movimiento(
    id: 'l$ventaId',
    fecha: a(10),
    tipo: TipoMovimiento.venta,
    productoId: 'p',
    producto: 'Queso',
    forma: FormaConteo.porKilo,
    marca: 'A',
    cantidad: 1000,
    importe: 650,
    ventaId: ventaId,
    anulada: anulada,
  );

  test('opening cash, sales and change add up per way of paying', () {
    final ventas = [
      Venta(
        id: 'v1',
        fecha: a(9),
        total: 650,
        tasa: 88623,
        pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 1000)],
      ),
      Venta(
        id: 'v2',
        fecha: a(10),
        total: 1000,
        tasa: 88623,
        pagos: const [
          PagoVenta(medio: MedioPago.zelle, monto: 500),
          PagoVenta(medio: MedioPago.pagoMovil, monto: 443115),
        ],
      ),
    ];
    final saldos = saldosDeCaja(
      movimientosDeCaja(caja: caja, ventas: ventas, lineas: [linea('v1')]),
    );
    expect(saldos[MedioPago.efectivoDolares], 2000 + 1000 - 350);
    expect(saldos[MedioPago.efectivoBolivares], 500000);
    expect(saldos[MedioPago.zelle], 500);
    expect(saldos[MedioPago.pagoMovil], 443115);
  });

  test('change goes back in bolívares when no dollar cash came in', () {
    final venta = Venta(
      id: 'v1',
      fecha: a(9),
      total: 50,
      tasa: 10000,
      pagos: const [
        PagoVenta(medio: MedioPago.efectivoBolivares, monto: 10000),
      ],
    );
    final saldos = saldosDeCaja(movimientosDeCaja(caja: caja, ventas: [venta]));
    expect(saldos[MedioPago.efectivoBolivares], 500000 + 10000 - 5000);
  });

  test('expenses, income, supplier payments and refunds take or add', () {
    final compra = Compra(
      id: 'c1',
      fecha: a(11),
      proveedor: 'Frigorífico 1',
      lineas: const [
        LineaCompra(
          productoId: 'p',
          producto: 'Carne',
          forma: FormaConteo.porKilo,
          marca: 'Propia',
          cantidad: 1000,
          costo: 400,
        ),
      ],
      medio: MedioPago.efectivoDolares,
    );
    final movimientos = movimientosDeCaja(
      caja: caja,
      lineas: [linea('v9', anulada: true)],
      compras: [compra],
      pagos: [
        Pago(
          compraId: 'c0',
          fecha: a(12),
          medio: MedioPago.zelle,
          monto: 1500,
          entregado: 1500,
        ),
      ],
      gastos: [
        Gasto(
          fecha: a(13),
          categoria: CategoriaGasto.servicios,
          medio: MedioPago.efectivoBolivares,
          monto: 180000,
        ),
        Gasto(
          fecha: a(14),
          categoria: CategoriaGasto.aporteDueno,
          medio: MedioPago.efectivoDolares,
          monto: 5000,
        ),
      ],
    );
    final saldos = saldosDeCaja(movimientos);
    expect(saldos[MedioPago.efectivoDolares], 2000 - 650 - 400 + 5000);
    expect(saldos[MedioPago.efectivoBolivares], 500000 - 180000);
    expect(saldos[MedioPago.zelle], -1500);
    expect(movimientos.first.tipo, TipoMovimientoCaja.ingreso);
    expect(movimientos.last.tipo, TipoMovimientoCaja.apertura);
  });

  test('a return is paid back the way it was recorded, at its rate', () {
    final devolucion = Movimiento(
      id: 'd1',
      fecha: a(11),
      tipo: TipoMovimiento.devolucionCliente,
      productoId: 'p',
      producto: 'Queso',
      forma: FormaConteo.porKilo,
      marca: 'A',
      cantidad: 500,
      importe: 325,
      tasa: 88623,
      medioReembolso: MedioPago.pagoMovil,
    );
    final movimientos = movimientosDeCaja(caja: caja, lineas: [devolucion]);
    expect(saldosDeCaja(movimientos)[MedioPago.pagoMovil], -288025);
    expect(saldosDeCaja(movimientos)[MedioPago.efectivoDolares], 2000);
  });

  test('money a supplier hands back for returned goods comes in', () {
    final devolucion = DevolucionProveedor(
      fecha: a(15),
      proveedor: 'Frigorífico 1',
      motivo: MotivoDevolucion.danado,
      lineas: const [
        LineaCompra(
          productoId: 'p',
          producto: 'Chuleta',
          forma: FormaConteo.porKilo,
          marca: 'Propia',
          cantidad: 3200,
          costo: 700,
        ),
      ],
      compensacion: Compensacion.dinero,
      medio: MedioPago.efectivoDolares,
      entregado: 2240,
    );
    final descuento = DevolucionProveedor(
      fecha: a(15),
      proveedor: 'Frigorífico 1',
      motivo: MotivoDevolucion.danado,
      lineas: devolucion.lineas,
      compensacion: Compensacion.descuento,
      compraId: 'c1',
    );
    final saldos = saldosDeCaja(
      movimientosDeCaja(
        caja: caja,
        devolucionesProveedor: [devolucion, descuento],
      ),
    );
    expect(saldos[MedioPago.efectivoDolares], 2000 + 2240);
  });

  test('a sale cancelled later counts in the till open at that moment', () {
    final anulada = linea('v1').anulado(a(14));
    final manana = caja.cerradaCon(fecha: a(12), contado: const {});
    final tarde = Caja(id: 'k2', abierta: a(13), fondoDolares: 0);
    bool tieneDevolucion(Caja c) => movimientosDeCaja(
      caja: c,
      lineas: [anulada],
    ).any((m) => m.tipo == TipoMovimientoCaja.devolucion);
    expect(tieneDevolucion(manana), isFalse);
    expect(tieneDevolucion(tarde), isTrue);
  });

  test('each ticket says how many products it carried', () {
    final ventas = [
      Venta(
        id: 'v1',
        fecha: a(9),
        total: 650,
        pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 650)],
      ),
      Venta(
        id: 'v2',
        fecha: a(10),
        total: 1950,
        pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 1950)],
      ),
    ];
    final movimientos = movimientosDeCaja(
      caja: caja,
      ventas: ventas,
      // The lines of the two tickets, mixed, plus one of another day.
      lineas: [linea('v2'), linea('v1'), linea('v2'), linea('v2'), linea('v9')],
    );
    final detalles = [
      for (final m in movimientos)
        if (m.tipo == TipoMovimientoCaja.venta) m.detalle,
    ];
    expect(
      detalles,
      containsAll(['Ticket · 1 producto', 'Ticket · 3 productos']),
    );
  });

  test('only what happened while the till was open counts', () {
    final cerrada = caja.cerradaCon(fecha: a(12), contado: const {});
    final gastos = [
      Gasto(
        fecha: DateTime(2026, 10, 26, 18),
        categoria: CategoriaGasto.sueldos,
        medio: MedioPago.efectivoDolares,
        monto: 100,
      ),
      Gasto(
        fecha: a(13),
        categoria: CategoriaGasto.sueldos,
        medio: MedioPago.efectivoDolares,
        monto: 100,
      ),
    ];
    final movimientos = movimientosDeCaja(caja: cerrada, gastos: gastos);
    expect(movimientos.single.tipo, TipoMovimientoCaja.apertura);
  });

  group('credit sales', () {
    final aCredito = Venta(
      id: 'c1',
      fecha: a(9),
      total: 1000,
      tasa: 88623,
      pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 300)],
      clienteId: 'k',
      vence: DateTime(2026, 11, 10),
      credito: 700,
    );
    Movimiento lineaDe(String id, int importe, {bool anulada = false}) =>
        Movimiento(
          id: id,
          fecha: a(9),
          anuladaEl: anulada ? a(11) : null,
          tipo: TipoMovimiento.venta,
          productoId: 'p',
          producto: 'Queso',
          forma: FormaConteo.porKilo,
          marca: 'A',
          cantidad: 1000,
          importe: importe,
          ventaId: 'c1',
          anulada: anulada,
        );

    test('only what was paid at the counter enters the till', () {
      final movimientos = movimientosDeCaja(
        caja: caja,
        ventas: [aCredito],
        lineas: [lineaDe('l1', 1000)],
        clientes: const [Cliente(id: 'k', nombre: 'Abasto La Esquina')],
      );
      expect(saldosDeCaja(movimientos)[MedioPago.efectivoDolares], 2300);
      final venta = movimientos.firstWhere(
        (m) => m.tipo == TipoMovimientoCaja.venta,
      );
      expect(
        venta.detalle,
        'Ticket · 1 producto · a crédito (Abasto La Esquina)',
      );
    });

    test('a customer payment enters by the way it was made', () {
      final abonos = [
        AbonoCliente(
          clienteId: 'k',
          ventaId: 'c1',
          fecha: a(12),
          medio: MedioPago.pagoMovil,
          monto: 100,
          entregado: 88623,
          tasa: 88623,
        ),
        AbonoCliente(
          clienteId: 'k',
          ventaId: 'c1',
          fecha: a(13),
          medio: MedioPago.efectivoDolares,
          monto: 200,
          entregado: 200,
        ),
      ];
      final movimientos = movimientosDeCaja(
        caja: caja,
        ventas: [aCredito],
        abonos: abonos,
        clientes: const [Cliente(id: 'k', nombre: 'Abasto La Esquina')],
      );
      final saldos = saldosDeCaja(movimientos);
      expect(saldos[MedioPago.pagoMovil], 88623);
      expect(saldos[MedioPago.efectivoDolares], 2000 + 300 + 200);
      expect(
        movimientos.where((m) => m.tipo == TipoMovimientoCaja.abonoCliente),
        hasLength(2),
      );
      expect(movimientos.first.detalle, 'Abono · Abasto La Esquina');
    });

    test('a payment made before the till opened is not in it', () {
      final antes = AbonoCliente(
        clienteId: 'k',
        ventaId: 'c1',
        fecha: DateTime(2026, 10, 26, 18),
        medio: MedioPago.zelle,
        monto: 100,
        entregado: 100,
      );
      final saldos = saldosDeCaja(
        movimientosDeCaja(caja: caja, abonos: [antes]),
      );
      expect(saldos.containsKey(MedioPago.zelle), isFalse);
    });

    test('a cancelled line takes the debt off before any cash goes back', () {
      // $7,00 owed: a $4,00 line cancelled comes off the debt, no money back.
      final movimientos = movimientosDeCaja(
        caja: caja,
        ventas: [aCredito],
        lineas: [lineaDe('l1', 600), lineaDe('l2', 400, anulada: true)],
      );
      expect(
        movimientos.where((m) => m.tipo == TipoMovimientoCaja.devolucion),
        isEmpty,
      );
    });

    test('only what goes over the debt is handed back in cash', () {
      // Both lines cancelled: $10,00 minus the $7,00 owed is $3,00 paid.
      final movimientos = movimientosDeCaja(
        caja: caja,
        ventas: [aCredito],
        lineas: [
          lineaDe('l1', 600, anulada: true),
          lineaDe('l2', 400, anulada: true),
        ],
      );
      final devuelto = saldosDeCaja(
        movimientos
            .where((m) => m.tipo == TipoMovimientoCaja.devolucion)
            .toList(),
      );
      expect(devuelto[MedioPago.efectivoDolares], -300);
    });
  });

  test('the total in dollars converts bolívares at the rate', () {
    expect(
      totalEnDolares({
        MedioPago.efectivoDolares: 1000,
        MedioPago.pagoMovil: 88623,
      }, 88623),
      1100,
    );
  });
}
