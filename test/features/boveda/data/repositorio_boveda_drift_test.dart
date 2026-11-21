import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/base_datos/base_datos.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/data/repositorio_boveda_drift.dart';
import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';

void main() {
  late BaseDatos db;
  late RepositorioBovedaDrift repositorio;

  setUp(() {
    db = BaseDatos(NativeDatabase.memory());
    repositorio = RepositorioBovedaDrift(db);
  });

  tearDown(() => db.close());

  test('a period is kept open, then closed with its count', () async {
    final abierto = await repositorio.abrir(
      PeriodoBoveda(
        abierta: DateTime(2026, 11, 20, 8),
        fondo: const {MedioPago.efectivoDolares: 100000},
      ),
    );
    expect(await repositorio.obtenerPeriodos(), [abierto]);
    final cerrado = abierto.cerradoCon(
      fecha: DateTime(2026, 11, 20, 20),
      contado: const {MedioPago.efectivoDolares: 99000, MedioPago.zelle: 500},
      nota: 'Faltan 10',
    );
    await repositorio.guardarCierre(cerrado);
    expect(await repositorio.obtenerPeriodos(), [cerrado]);
    // Opening it again empties the closing fields.
    await repositorio.guardarCierre(abierto);
    expect(await repositorio.obtenerPeriodos(), [abierto]);
  });

  test('hand movements are kept and can be taken back', () async {
    final registro = await repositorio.crearRegistro(
      RegistroBoveda(
        fecha: DateTime(2026, 11, 20, 10),
        tipo: TipoRegistroBoveda.nomina,
        medio: MedioPago.efectivoDolares,
        monto: 48000,
        nota: 'Nómina · Quincena',
      ),
    );
    expect(await repositorio.obtenerRegistros(), [registro]);
    await repositorio.quitarRegistro(registro.id);
    expect(await repositorio.obtenerRegistros(), isEmpty);
  });
}
