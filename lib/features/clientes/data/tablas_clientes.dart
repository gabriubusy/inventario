import 'package:drift/drift.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/salidas/data/tablas_ventas.dart';

@DataClassName('FilaCliente')
class Clientes extends Table {
  TextColumn get id => text()();
  TextColumn get nombre => text()();

  /// Name without case or accents; unique like the product's.
  TextColumn get nombreClave => text().unique()();
  TextColumn get telefono => text()();
  TextColumn get nota => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// What customers paid towards their credit sales.
@DataClassName('FilaAbonoCliente')
class AbonosCliente extends Table {
  TextColumn get id => text()();
  TextColumn get clienteId => text()();
  TextColumn get ventaId =>
      text().references(Ventas, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get fecha => dateTime()();
  TextColumn get medio => textEnum<MedioPago>()();

  /// Dollar hundredths taken off the debt.
  IntColumn get monto => integer()();

  /// Hundredths of the medio's own currency.
  IntColumn get entregado => integer()();
  IntColumn get tasa => integer().nullable()();
  TextColumn get referencia => text()();
  TextColumn get nota => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
