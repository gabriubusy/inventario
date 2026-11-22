import 'package:inventario/app/base_datos/nuevo_id.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/repositorio_clientes.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';

/// For tests; the app keeps customers in SQLite.
class RepositorioClientesEnMemoria implements RepositorioClientes {
  RepositorioClientesEnMemoria([List<Cliente> iniciales = const []])
    : _clientes = [...iniciales];

  final List<Cliente> _clientes;

  @override
  Future<List<Cliente>> obtenerTodos() async => List.unmodifiable(_clientes);

  @override
  Future<ResultadoGuardarCliente> crear(DatosCliente datos) async {
    if (_nombreUsado(datos.nombre)) return const NombreClienteRepetido();
    final cliente = _desde(nuevoId('c'), datos);
    _clientes.add(cliente);
    return ClienteGuardado(cliente);
  }

  @override
  Future<ResultadoGuardarCliente> actualizar(
    String id,
    DatosCliente datos,
  ) async {
    if (_nombreUsado(datos.nombre, salvo: id)) {
      return const NombreClienteRepetido();
    }
    final cliente = _desde(id, datos);
    _clientes[_clientes.indexWhere((c) => c.id == id)] = cliente;
    return ClienteGuardado(cliente);
  }

  bool _nombreUsado(String nombre, {String? salvo}) {
    final clave = normalizarParaBusqueda(nombre);
    return _clientes.any(
      (c) => c.id != salvo && normalizarParaBusqueda(c.nombre) == clave,
    );
  }

  Cliente _desde(String id, DatosCliente datos) => Cliente(
    id: id,
    nombre: datos.nombre,
    telefono: datos.telefono,
    nota: datos.nota,
  );
}
