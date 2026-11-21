import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

void main() {
  var ahora = DateTime(2026, 10, 27, 8);
  late RepositorioVentasEnMemoria ventas;
  late ControladorCaja caja;

  setUp(() async {
    ahora = DateTime(2026, 10, 27, 8);
    ventas = RepositorioVentasEnMemoria();
    caja = ControladorCaja(
      RepositorioCajasEnMemoria(),
      ventas,
      ahora: () => ahora,
    );
    await caja.cargar();
  });

  tearDown(() {
    caja.dispose();
  });

  test('it starts closed and opens with its cash', () async {
    expect(caja.abierta, isNull);
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    expect(caja.saldosDe(caja.abierta!), {MedioPago.efectivoDolares: 2000});
  });

  test('a sale read on load moves the balance', () async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    ahora = DateTime(2026, 10, 27, 10);
    await ventas.registrar(
      Venta(
        fecha: ahora,
        total: 500,
        pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 500)],
      ),
    );
    await caja.cargar();
    expect(caja.saldosDe(caja.abierta!)[MedioPago.efectivoDolares], 2500);
  });

  test('closing keeps what was counted and leaves no till open', () async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    ahora = DateTime(2026, 10, 27, 20);
    final cerrada = await caja.cerrar({
      MedioPago.efectivoDolares: 1900,
    }, nota: 'Faltan 1');
    expect(cerrada?.contado, {MedioPago.efectivoDolares: 1900});
    expect(caja.abierta, isNull);
    expect(caja.ultimaCerrada?.nota, 'Faltan 1');
  });
}
