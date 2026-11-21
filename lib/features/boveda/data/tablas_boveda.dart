import 'package:drift/drift.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';

/// The vault between two counts. Amounts by way of paying are kept as
/// text, "medio=monto;…", since the ways of paying may grow.
@DataClassName('FilaPeriodoBoveda')
class PeriodosBoveda extends Table {
  TextColumn get id => text()();
  DateTimeColumn get abierta => dateTime()();
  TextColumn get fondo => text()();
  DateTimeColumn get cerrada => dateTime().nullable()();
  TextColumn get contado => text()();
  TextColumn get nota => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Money put in or taken out of the vault by hand.
@DataClassName('FilaRegistroBoveda')
class RegistrosBoveda extends Table {
  TextColumn get id => text()();
  DateTimeColumn get fecha => dateTime()();
  TextColumn get tipo => textEnum<TipoRegistroBoveda>()();
  TextColumn get medio => textEnum<MedioPago>()();
  IntColumn get monto => integer()();
  TextColumn get nota => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
