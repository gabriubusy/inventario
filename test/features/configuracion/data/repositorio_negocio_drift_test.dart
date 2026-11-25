import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/base_datos/base_datos.dart';
import 'package:inventario/features/configuracion/data/repositorio_negocio_drift.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';

void main() {
  late BaseDatos db;
  late RepositorioNegocioDrift repositorio;

  setUp(() {
    db = BaseDatos(NativeDatabase.memory());
    repositorio = RepositorioNegocioDrift(db);
  });

  tearDown(() => db.close());

  test('a new install starts with the shop details', () async {
    final datos = await repositorio.leer();
    expect(datos, DatosNegocio.inicial);
    expect(datos.encabezado, "Carnicería Cheche's · RIF V-27782015-0");
    expect(datos.correoRecuperacion, 'chechetores73@gmail.com');
  });

  test('what the user saves replaces them, even if left empty', () async {
    await repositorio.guardar(const DatosNegocio());
    expect(await repositorio.leer(), const DatosNegocio());
    await repositorio.guardar(const DatosNegocio(nombre: 'Otro'));
    expect((await repositorio.leer()).nombre, 'Otro');
  });
}
