import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';
import 'package:inventario/features/boveda/domain/repositorio_boveda.dart';

/// For tests; lost when the app closes.
class RepositorioBovedaEnMemoria implements RepositorioBoveda {
  final List<PeriodoBoveda> _periodos = [];
  final List<RegistroBoveda> _registros = [];
  var _ultimoId = 0;

  @override
  Future<List<PeriodoBoveda>> obtenerPeriodos() async =>
      List.unmodifiable(_periodos);

  @override
  Future<PeriodoBoveda> abrir(PeriodoBoveda periodo) async {
    final guardado = periodo.conId('b${++_ultimoId}');
    _periodos.add(guardado);
    return guardado;
  }

  @override
  Future<void> guardarCierre(PeriodoBoveda periodo) async {
    final i = _periodos.indexWhere((p) => p.id == periodo.id);
    if (i != -1) _periodos[i] = periodo;
  }

  @override
  Future<List<RegistroBoveda>> obtenerRegistros() async =>
      List.unmodifiable(_registros);

  @override
  Future<RegistroBoveda> crearRegistro(RegistroBoveda registro) async {
    final guardado = registro.conId('r${++_ultimoId}');
    _registros.add(guardado);
    return guardado;
  }

  @override
  Future<void> quitarRegistro(String id) async =>
      _registros.removeWhere((r) => r.id == id);
}
