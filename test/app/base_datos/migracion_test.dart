import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/base_datos/base_datos.dart';

void main() {
  late Directory carpeta;

  setUp(() async => carpeta = await Directory.systemTemp.createTemp('migra'));
  tearDown(() => carpeta.delete(recursive: true));

  test('a database from version 2 opens and reaches today\'s tables', () async {
    final archivo = File('${carpeta.path}/v2.sqlite');
    // Today's tables trimmed back to what version 2 had.
    final nueva = BaseDatos(NativeDatabase(archivo));
    await nueva.customStatement('SELECT 1');
    for (final tabla in [
      'abonos_cliente',
      'clientes',
      'pagos_venta',
      'ventas',
      'cajas',
      'gastos',
      'lineas_devolucion',
      'devoluciones_proveedor',
      'negocio',
      'reglas_precio',
    ]) {
      await nueva.customStatement('DROP TABLE $tabla');
    }
    await nueva.customStatement('DROP INDEX IF EXISTS ventas_fecha');
    await nueva.customStatement('ALTER TABLE movimientos DROP COLUMN venta_id');
    await nueva.customStatement(
      'ALTER TABLE movimientos DROP COLUMN medio_reembolso',
    );
    await nueva.customStatement(
      'ALTER TABLE movimientos DROP COLUMN anulada_el',
    );
    await nueva.customStatement('ALTER TABLE compras DROP COLUMN recibida_el');
    for (final columna in ['piezas_recibidas', 'cantidad_recibida']) {
      await nueva.customStatement(
        'ALTER TABLE lineas_compra DROP COLUMN $columna',
      );
    }
    await nueva.customStatement('ALTER TABLE lotes_marca DROP COLUMN vence');
    await nueva.customStatement('PRAGMA user_version = 2');
    await nueva.close();

    final vieja = BaseDatos(NativeDatabase(archivo));
    addTearDown(vieja.close);
    await vieja.customSelect('SELECT lista FROM ventas').get();
    await vieja.customSelect('SELECT venta_id FROM movimientos').get();
    await vieja.customSelect('SELECT recibida_el FROM compras').get();
    await vieja
        .customSelect('SELECT cantidad_recibida FROM lineas_compra')
        .get();
    await vieja.customSelect('SELECT vence FROM lotes_marca').get();
    await vieja
        .customSelect('SELECT cliente_id, vence, credito FROM ventas')
        .get();
    await vieja.customSelect('SELECT nombre_clave FROM clientes').get();
    await vieja.customSelect('SELECT monto FROM abonos_cliente').get();
    final indices = await vieja
        .customSelect(
          "SELECT name FROM sqlite_master WHERE name = 'ventas_fecha'",
        )
        .get();
    expect(indices, hasLength(1));
  });

  test('a version 12 database keeps its sales and gains credit', () async {
    final archivo = File('${carpeta.path}/v12.sqlite');
    final nueva = BaseDatos(NativeDatabase(archivo));
    await nueva.customStatement('SELECT 1');
    await nueva.customStatement(
      'INSERT INTO ventas (id, fecha, total, lista) '
      "VALUES ('t1', '2026-11-01T10:00:00.000', 500, 'detal')",
    );
    await nueva.customStatement('DROP TABLE abonos_cliente');
    await nueva.customStatement('DROP TABLE clientes');
    for (final columna in ['cliente_id', 'vence', 'credito']) {
      await nueva.customStatement('ALTER TABLE ventas DROP COLUMN $columna');
    }
    await nueva.customStatement(
      'ALTER TABLE negocio DROP COLUMN correo_recuperacion',
    );
    await nueva.customStatement('PRAGMA user_version = 12');
    await nueva.close();

    final vieja = BaseDatos(NativeDatabase(archivo));
    addTearDown(vieja.close);
    final filas = await vieja
        .customSelect('SELECT total, credito, cliente_id FROM ventas')
        .get();
    expect(filas.single.read<int>('total'), 500);
    expect(filas.single.read<int>('credito'), 0);
    expect(filas.single.data['cliente_id'], isNull);
    await vieja.customSelect('SELECT id FROM clientes').get();
    await vieja.customSelect('SELECT id FROM abonos_cliente').get();
    final negocio = await vieja
        .customSelect('SELECT correo_recuperacion FROM negocio')
        .get();
    expect(
      negocio.single.read<String>('correo_recuperacion'),
      'chechetores73@gmail.com',
    );
  });
}
