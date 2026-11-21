import 'package:drift/drift.dart';
import 'package:inventario/app/base_datos/base_datos.dart';
import 'package:inventario/app/base_datos/nuevo_id.dart';
import 'package:inventario/core/montos_por_medio.dart';
import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';
import 'package:inventario/features/boveda/domain/repositorio_boveda.dart';

class RepositorioBovedaDrift implements RepositorioBoveda {
  RepositorioBovedaDrift(this._db);

  final BaseDatos _db;

  @override
  Future<List<PeriodoBoveda>> obtenerPeriodos() async => [
    for (final f in await _db.select(_db.periodosBoveda).get())
      PeriodoBoveda(
        id: f.id,
        abierta: f.abierta,
        fondo: montosDeTexto(f.fondo),
        cerrada: f.cerrada,
        contado: montosDeTexto(f.contado),
        nota: f.nota,
      ),
  ];

  @override
  Future<PeriodoBoveda> abrir(PeriodoBoveda periodo) async {
    final guardado = periodo.conId(nuevoId('b'));
    await _db.into(_db.periodosBoveda).insert(_fila(guardado));
    return guardado;
  }

  @override
  Future<void> guardarCierre(PeriodoBoveda periodo) => (_db.update(
    _db.periodosBoveda,
  )..where((t) => t.id.equals(periodo.id))).write(_fila(periodo));

  PeriodosBovedaCompanion _fila(PeriodoBoveda p) => PeriodosBovedaCompanion(
    id: Value(p.id),
    abierta: Value(p.abierta),
    fondo: Value(textoDeMontos(p.fondo)),
    cerrada: Value(p.cerrada),
    contado: Value(textoDeMontos(p.contado)),
    nota: Value(p.nota),
  );

  @override
  Future<List<RegistroBoveda>> obtenerRegistros() async => [
    for (final f in await _db.select(_db.registrosBoveda).get())
      RegistroBoveda(
        id: f.id,
        fecha: f.fecha,
        tipo: f.tipo,
        medio: f.medio,
        monto: f.monto,
        nota: f.nota,
      ),
  ];

  @override
  Future<RegistroBoveda> crearRegistro(RegistroBoveda registro) async {
    final guardado = registro.conId(nuevoId('r'));
    await _db
        .into(_db.registrosBoveda)
        .insert(
          RegistrosBovedaCompanion.insert(
            id: guardado.id,
            fecha: guardado.fecha,
            tipo: guardado.tipo,
            medio: guardado.medio,
            monto: guardado.monto,
            nota: guardado.nota,
          ),
        );
    return guardado;
  }

  @override
  Future<void> quitarRegistro(String id) =>
      (_db.delete(_db.registrosBoveda)..where((t) => t.id.equals(id))).go();
}
