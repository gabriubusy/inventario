import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';

abstract interface class RepositorioClientes {
  Future<List<Cliente>> obtenerTodos();

  Future<ResultadoGuardarCliente> crear(DatosCliente datos);

  Future<ResultadoGuardarCliente> actualizar(String id, DatosCliente datos);
}
