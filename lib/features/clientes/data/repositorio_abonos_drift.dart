import 'package:drift/drift.dart';
import 'package:inventario/app/base_datos/base_datos.dart';
import 'package:inventario/app/base_datos/nuevo_id.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/repositorio_abonos.dart';

class RepositorioAbonosDrift implements RepositorioAbonos {
  RepositorioAbonosDrift(this._db);

  final BaseDatos _db;

  @override
  Future<List<AbonoCliente>> obtenerTodos() async {
    final filas = await (_db.select(
      _db.abonosCliente,
    )..orderBy([(t) => OrderingTerm(expression: t.fecha)])).get();
    return [
      for (final f in filas)
        AbonoCliente(
          id: f.id,
          clienteId: f.clienteId,
          ventaId: f.ventaId,
          fecha: f.fecha,
          medio: f.medio,
          monto: f.monto,
          entregado: f.entregado,
          tasa: f.tasa,
          referencia: f.referencia,
          nota: f.nota,
        ),
    ];
  }

  @override
  Future<AbonoCliente> crear(AbonoCliente abono) async {
    final guardado = abono.conId(nuevoId('a'));
    await _db
        .into(_db.abonosCliente)
        .insert(
          AbonosClienteCompanion.insert(
            id: guardado.id,
            clienteId: guardado.clienteId,
            ventaId: guardado.ventaId,
            fecha: guardado.fecha,
            medio: guardado.medio,
            monto: guardado.monto,
            entregado: guardado.entregado,
            tasa: Value(guardado.tasa),
            referencia: guardado.referencia,
            nota: guardado.nota,
          ),
        );
    return guardado;
  }

  @override
  Future<void> borrar(String id) =>
      (_db.delete(_db.abonosCliente)..where((t) => t.id.equals(id))).go();
}
