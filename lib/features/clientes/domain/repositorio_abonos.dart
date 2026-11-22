import 'package:inventario/features/clientes/domain/abono_cliente.dart';

abstract interface class RepositorioAbonos {
  Future<List<AbonoCliente>> obtenerTodos();

  /// Stores it and returns it with its new id.
  Future<AbonoCliente> crear(AbonoCliente abono);

  /// Only to undo the abono just made.
  Future<void> borrar(String id);
}
