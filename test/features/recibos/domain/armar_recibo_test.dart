import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lista_precio.dart';
import 'package:inventario/features/recibos/domain/armar_recibo.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

void main() {
  Movimiento linea(
    String producto,
    int cantidad,
    int importe, {
    int piezas = 0,
    bool anulada = false,
  }) => Movimiento(
    fecha: DateTime(2026, 11, 22, 16, 48),
    tipo: TipoMovimiento.venta,
    productoId: producto,
    producto: producto,
    forma: FormaConteo.porKilo,
    marca: 'Propia',
    piezas: piezas,
    cantidad: cantidad,
    importe: importe,
    ventaId: 'v2',
    anulada: anulada,
  );

  final venta = Venta(
    id: 'v2',
    fecha: DateTime(2026, 11, 22, 16, 48),
    total: 2580,
    tasa: 9647,
    pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 3000)],
  );
  final anterior = Venta(
    id: 'v1',
    fecha: DateTime(2026, 11, 22, 9, 5),
    total: 100,
    pagos: const [],
  );
  final deAyer = Venta(
    id: 'v0',
    fecha: DateTime(2026, 11, 21, 18),
    total: 100,
    pagos: const [],
  );
  final lineas = [
    linea('Queso blanco duro', 1200, 960),
    linea('Carne molida', 2000, 1100),
  ];

  test('the ticket number is the sale\'s place among the day\'s sales', () {
    expect(numeroDeTicket(venta, [deAyer, anterior, venta]), 'V-002');
    expect(numeroDeTicket(anterior, [venta, anterior, deAyer]), 'V-001');
  });

  test('the number does not change when later sales are added', () {
    final despues = Venta(
      id: 'v3',
      fecha: DateTime(2026, 11, 22, 17),
      total: 1,
      pagos: const [],
    );
    expect(numeroDeTicket(venta, [anterior, venta, despues]), 'V-002');
  });

  test('a receipt carries lines, dollar and Bs totals and the rate', () {
    final recibo = armarRecibo(
      venta: venta,
      lineas: lineas,
      todas: [anterior, venta],
    )!;
    expect(recibo.numero, 'V-002');
    expect(recibo.fecha, venta.fecha);
    expect(recibo.lineas.map((l) => l.producto), [
      'Queso blanco duro',
      'Carne molida',
    ]);
    expect(recibo.lineas.first.textoCantidad, '1,2 kg');
    expect(recibo.lineas.first.precioUnitario, 800);
    expect(recibo.total, 2580);
    expect(recibo.totalBolivares, 248893);
    expect(recibo.tasa, 9647);
  });

  test('change comes out in dollars and Bs from the payments', () {
    final recibo = armarRecibo(venta: venta, lineas: lineas, todas: [venta])!;
    expect(recibo.tieneVuelto, isTrue);
    expect(recibo.vuelto, 420);
    expect(recibo.vueltoBolivares, 40517);
    expect(recibo.pagos.single.textoMonto, '\$ 30,00');
  });

  test('a mixed payment lists each way in its own currency', () {
    final mixta = Venta(
      id: 'v2',
      fecha: venta.fecha,
      total: 2580,
      tasa: 9647,
      pagos: const [
        PagoVenta(medio: MedioPago.efectivoDolares, monto: 1000),
        PagoVenta(
          medio: MedioPago.pagoMovil,
          monto: 152_000,
          referencia: '0123',
        ),
      ],
    );
    final recibo = armarRecibo(venta: mixta, lineas: lineas, todas: [mixta])!;
    expect(recibo.pagos.map((p) => p.textoMonto), ['\$ 10,00', '1.520,00 Bs']);
    expect(recibo.pagos.last.referencia, '0123');
    expect(recibo.vuelto, 0);
    expect(recibo.tieneVuelto, isFalse);
  });

  test('whole pieces read as pieces plus their weight', () {
    final recibo = armarRecibo(
      venta: venta,
      lineas: [linea('Jamón', 4200, 3000, piezas: 1)],
      todas: [venta],
    )!;
    expect(recibo.lineas.single.textoCantidad, '1 pieza · 4,2 kg');
  });

  test('cancelled lines are left out and nothing left gives no receipt', () {
    final recibo = armarRecibo(
      venta: venta,
      lineas: [...lineas, linea('Anulado', 100, 10, anulada: true)],
      todas: [venta],
    )!;
    expect(recibo.lineas, hasLength(2));
    expect(
      armarRecibo(
        venta: venta,
        lineas: [linea('Anulado', 100, 10, anulada: true)],
        todas: [venta],
      ),
      isNull,
    );
  });

  test('a sale without a rate has no Bs figures; list and shop carry over', () {
    final sinTasa = Venta(
      id: 'v2',
      fecha: venta.fecha,
      total: 960,
      pagos: const [PagoVenta(medio: MedioPago.zelle, monto: 960)],
      lista: ListaPrecio.mayor,
    );
    final recibo = armarRecibo(
      venta: sinTasa,
      lineas: lineas,
      todas: [sinTasa],
      negocio: const DatosNegocio(nombre: 'La Granja'),
    )!;
    expect(recibo.totalBolivares, isNull);
    expect(recibo.tasa, isNull);
    expect(recibo.lista, ListaPrecio.mayor);
    expect(recibo.negocio.nombre, 'La Granja');
  });

  test('a credit sale says who owes and how much', () {
    final aCredito = Venta(
      id: 'v2',
      fecha: venta.fecha,
      total: 2580,
      tasa: 9647,
      pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 500)],
      clienteId: 'c1',
      credito: 2080,
    );
    final recibo = armarRecibo(
      venta: aCredito,
      lineas: lineas,
      todas: [aCredito],
      cliente: 'Abasto La Esquina',
    )!;
    expect(recibo.esACredito, isTrue);
    expect(recibo.credito, 2080);
    expect(recibo.cliente, 'Abasto La Esquina');
    expect(recibo.tieneVuelto, isFalse);
  });

  test('a sale paid in full is not on credit', () {
    final recibo = armarRecibo(venta: venta, lineas: lineas, todas: [venta])!;
    expect(recibo.esACredito, isFalse);
    expect(recibo.cliente, isEmpty);
  });

  test('an empty shop is valid', () {
    final recibo = armarRecibo(venta: venta, lineas: lineas, todas: [venta])!;
    expect(recibo.negocio.vacio, isTrue);
  });
}
