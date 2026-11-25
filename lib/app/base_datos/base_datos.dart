import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/data/tablas_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/caja/data/tabla_cajas.dart';
import 'package:inventario/features/clientes/data/tablas_clientes.dart';
import 'package:inventario/features/compras/data/tabla_compras.dart';
import 'package:inventario/features/configuracion/data/tabla_negocio.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/devoluciones_proveedor/data/tablas_devoluciones_proveedor.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/compensacion.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/motivo_devolucion.dart';
import 'package:inventario/features/gastos/data/tabla_gastos.dart';
import 'package:inventario/features/gastos/domain/categoria_gasto.dart';
import 'package:inventario/features/incidencias/data/tabla_incidencias.dart';
import 'package:inventario/features/incidencias/domain/respuesta_proveedor.dart';
import 'package:inventario/features/incidencias/domain/tipo_incidencia.dart';
import 'package:inventario/features/movimientos/data/tabla_movimientos.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/data/tablas_productos.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lista_precio.dart';
import 'package:inventario/features/proveedores/data/tabla_proveedores.dart';
import 'package:inventario/features/salidas/data/tablas_ventas.dart';

part 'base_datos.g.dart';

/// The app's single SQLite file. Each feature declares its tables in its
/// own data/ folder; this only puts them together.
@DriftDatabase(
  tables: [
    Productos,
    LotesMarca,
    Presentaciones,
    Proveedores,
    Incidencias,
    Movimientos,
    Compras,
    LineasCompra,
    Pagos,
    Ventas,
    PagosVenta,
    Cajas,
    Gastos,
    DevolucionesProveedor,
    LineasDevolucion,
    Negocio,
    ReglasPrecio,
    PeriodosBoveda,
    RegistrosBoveda,
    Clientes,
    AbonosCliente,
  ],
)
class BaseDatos extends _$BaseDatos {
  BaseDatos(super.ejecutor);

  @override
  int get schemaVersion => 14;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, desde, _) async {
      // 2: purchases and payments to suppliers.
      if (desde < 2) {
        await m.createTable(compras);
        await m.createTable(lineasCompra);
        await m.createTable(pagos);
      }
      // 3: tickets with several products and how they were paid.
      if (desde < 3) {
        await m.createTable(ventas);
        await m.createIndex(ventasFecha);
        await m.createTable(pagosVenta);
        await m.addColumn(movimientos, movimientos.ventaId);
      }
      // 4: the till and the business's expenses and other income.
      if (desde < 4) {
        await m.createTable(cajas);
        await m.createTable(gastos);
      }
      // 5: how a customer return's money was handed back.
      if (desde < 5) {
        await m.addColumn(movimientos, movimientos.medioReembolso);
      }
      // 6: goods sent back to suppliers.
      if (desde < 6) {
        await m.createTable(devolucionesProveedor);
        await m.createTable(lineasDevolucion);
      }
      // 7: the shop's details, so a backup carries them.
      if (desde < 7) {
        await m.createTable(negocio);
      }
      // 8: Mayor and Especial price lists, and the list each sale used.
      if (desde < 8) {
        await m.createTable(reglasPrecio);
        // A database older than 3 got today's ventas, list column included.
        if (desde >= 3) await m.addColumn(ventas, ventas.lista);
      }
      // 9: when a sale was cancelled, for the till open at that moment.
      if (desde < 9) {
        await m.addColumn(movimientos, movimientos.anuladaEl);
      }
      // 10: an order raises the stock when its arrival is confirmed, so
      // older ones, which raised it when placed, count as received.
      if (desde < 10) {
        // A database older than 2 just got today's compras tables, these
        // columns included.
        if (desde >= 2) {
          await m.addColumn(compras, compras.recibidaEl);
          await m.addColumn(lineasCompra, lineasCompra.piezasRecibidas);
          await m.addColumn(lineasCompra, lineasCompra.cantidadRecibida);
        }
        await customStatement(
          'UPDATE lineas_compra SET piezas_recibidas = piezas, '
          'cantidad_recibida = cantidad',
        );
        await customStatement('UPDATE compras SET recibida_el = fecha');
      }
      // 11: the vault, apart from the till.
      if (desde < 11) {
        await m.createTable(periodosBoveda);
        await m.createTable(registrosBoveda);
      }
      // 12: expiry date of each brand lot.
      if (desde < 12) {
        await m.addColumn(lotesMarca, lotesMarca.vence);
      }
      // 13: customers, credit sales and what customers paid on them.
      if (desde < 13) {
        await m.createTable(clientes);
        // A database older than 3 just got today's ventas, columns included.
        if (desde >= 3) {
          await m.addColumn(ventas, ventas.clienteId);
          await m.addColumn(ventas, ventas.vence);
          await m.addColumn(ventas, ventas.credito);
        }
        await m.createTable(abonosCliente);
      }
      // 14: email used to recover the PIN and the vault's password.
      if (desde < 14) {
        // A database older than 7 just got today's negocio table, column
        // included.
        if (desde >= 7) {
          await m.addColumn(negocio, negocio.correoRecuperacion);
        }
      }
    },
    beforeOpen: (detalles) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // WAL survives a crash mid-write better; the browser build can't use it.
      if (!kIsWeb) await customStatement('PRAGMA journal_mode = WAL');
      // A new or upgraded install starts with the shop's own details; a row
      // that already exists (even emptied on purpose) is never touched.
      if (detalles.wasCreated || detalles.hadUpgrade) {
        await into(negocio).insert(
          NegocioCompanion.insert(
            id: const Value(1),
            nombre: DatosNegocio.inicial.nombre,
            rif: DatosNegocio.inicial.rif,
            direccion: DatosNegocio.inicial.direccion,
            telefono: DatosNegocio.inicial.telefono,
            correoRecuperacion: Value(DatosNegocio.inicial.correoRecuperacion),
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    },
  );
}
