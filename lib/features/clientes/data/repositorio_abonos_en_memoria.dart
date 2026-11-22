import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/repositorio_abonos.dart';

/// For tests; the app keeps payments in SQLite.
class RepositorioAbonosEnMemoria implements RepositorioAbonos {
  final _abonos = <AbonoCliente>[];
  var _ultimoId = 0;

  @override
  Future<List<AbonoCliente>> obtenerTodos() async => List.unmodifiable(_abonos);

  @override
  Future<AbonoCliente> crear(AbonoCliente abono) async {
    final guardado = abono.conId('a${++_ultimoId}');
    _abonos.add(guardado);
    return guardado;
  }

  @override
  Future<void> borrar(String id) async =>
      _abonos.removeWhere((a) => a.id == id);
}
