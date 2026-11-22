import 'package:drift/drift.dart';
import 'package:inventario/app/base_datos/base_datos.dart';
import 'package:inventario/app/base_datos/nuevo_id.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/repositorio_clientes.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';

class RepositorioClientesDrift implements RepositorioClientes {
  RepositorioClientesDrift(this._db);

  final BaseDatos _db;

  @override
  Future<List<Cliente>> obtenerTodos() async {
    final filas = await (_db.select(
      _db.clientes,
    )..orderBy([(t) => OrderingTerm(expression: t.rowId)])).get();
    return [
      for (final f in filas)
        Cliente(id: f.id, nombre: f.nombre, telefono: f.telefono, nota: f.nota),
    ];
  }

  @override
  Future<ResultadoGuardarCliente> crear(DatosCliente datos) =>
      _db.transaction(() async {
        if (await _nombreUsado(datos.nombre)) {
          return const NombreClienteRepetido();
        }
        final id = nuevoId('c');
        await _db.into(_db.clientes).insert(_fila(id, datos));
        return ClienteGuardado(_desde(id, datos));
      });

  @override
  Future<ResultadoGuardarCliente> actualizar(String id, DatosCliente datos) =>
      _db.transaction(() async {
        if (await _nombreUsado(datos.nombre, salvo: id)) {
          return const NombreClienteRepetido();
        }
        await (_db.update(
          _db.clientes,
        )..where((t) => t.id.equals(id))).write(_fila(id, datos));
        return ClienteGuardado(_desde(id, datos));
      });

  Future<bool> _nombreUsado(String nombre, {String? salvo}) async {
    final consulta = _db.select(_db.clientes)
      ..where((t) => t.nombreClave.equals(normalizarParaBusqueda(nombre)));
    if (salvo != null) consulta.where((t) => t.id.equals(salvo).not());
    return (await consulta.get()).isNotEmpty;
  }

  ClientesCompanion _fila(String id, DatosCliente datos) =>
      ClientesCompanion.insert(
        id: id,
        nombre: datos.nombre,
        nombreClave: normalizarParaBusqueda(datos.nombre),
        telefono: datos.telefono,
        nota: datos.nota,
      );

  Cliente _desde(String id, DatosCliente datos) => Cliente(
    id: id,
    nombre: datos.nombre,
    telefono: datos.telefono,
    nota: datos.nota,
  );
}
