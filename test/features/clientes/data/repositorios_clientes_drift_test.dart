import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/base_datos/base_datos.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/data/repositorio_abonos_drift.dart';
import 'package:inventario/features/clientes/data/repositorio_clientes_drift.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_drift.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

void main() {
  late BaseDatos db;
  late RepositorioClientesDrift clientes;
  late RepositorioAbonosDrift abonos;
  late RepositorioVentasDrift ventas;

  setUp(() {
    db = BaseDatos(NativeDatabase.memory());
    clientes = RepositorioClientesDrift(db);
    abonos = RepositorioAbonosDrift(db);
    ventas = RepositorioVentasDrift(db);
  });

  tearDown(() => db.close());

  test('a customer comes back as it was saved', () async {
    final resultado = await clientes.crear(
      const DatosCliente(
        nombre: 'Abasto La Esquina',
        telefono: '0414-5551234',
        nota: 'Paga los viernes',
      ),
    );
    final guardado = (resultado as ClienteGuardado).cliente;
    expect(await clientes.obtenerTodos(), [guardado]);
    expect(guardado.id, isNotEmpty);
  });

  test(
    'two customers cannot share a name, ignoring case and accents',
    () async {
      await clientes.crear(const DatosCliente(nombre: 'Doña Marisol'));
      expect(
        await clientes.crear(const DatosCliente(nombre: 'dona marisol')),
        isA<NombreClienteRepetido>(),
      );
      expect(await clientes.obtenerTodos(), hasLength(1));
    },
  );

  test('editing a customer keeps its id', () async {
    final primero = (await clientes.crear(
      const DatosCliente(nombre: 'Carlos'),
    ) as ClienteGuardado).cliente;
    await clientes.actualizar(
      primero.id,
      const DatosCliente(nombre: 'Carlos Mendoza'),
    );
    final todos = await clientes.obtenerTodos();
    expect(todos.single.id, primero.id);
    expect(todos.single.nombre, 'Carlos Mendoza');
  });

  test('a credit sale keeps its customer, due date and debt', () async {
    final venta = Venta(
      fecha: DateTime(2026, 11, 20, 10, 30, 5, 123),
      total: 9600,
      tasa: 96470,
      pagos: const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 2000)],
      clienteId: 'c1',
      vence: DateTime(2026, 12, 5),
      credito: 7600,
    );
    final guardada = await ventas.registrar(venta);
    final leida = (await ventas.obtenerTodas()).single;
    expect(leida, guardada);
    expect(leida.esACredito, isTrue);
    expect(leida.credito, 7600);
  });

  test('a customer payment comes back and goes with its sale', () async {
    final venta = await ventas.registrar(
      Venta(
        fecha: DateTime(2026, 11, 20),
        total: 9600,
        pagos: const [],
        clienteId: 'c1',
        vence: DateTime(2026, 12, 5),
        credito: 9600,
      ),
    );
    final abono = await abonos.crear(
      AbonoCliente(
        clienteId: 'c1',
        ventaId: venta.id,
        fecha: DateTime(2026, 11, 22, 9, 15, 0, 500),
        medio: MedioPago.pagoMovil,
        monto: 20000,
        entregado: 1929400,
        tasa: 96470,
        referencia: '004517',
        nota: 'Parcial',
      ),
    );
    expect(await abonos.obtenerTodos(), [abono]);
    await ventas.quitar(venta.id);
    expect(await abonos.obtenerTodos(), isEmpty);
  });

  test('a payment can be deleted alone', () async {
    final venta = await ventas.registrar(
      Venta(fecha: DateTime(2026, 11, 20), total: 100, pagos: const []),
    );
    final abono = await abonos.crear(
      AbonoCliente(
        clienteId: 'c1',
        ventaId: venta.id,
        fecha: DateTime(2026, 11, 22),
        medio: MedioPago.zelle,
        monto: 100,
        entregado: 100,
      ),
    );
    await abonos.borrar(abono.id);
    expect(await abonos.obtenerTodos(), isEmpty);
    expect(await ventas.obtenerTodas(), hasLength(1));
  });
}
