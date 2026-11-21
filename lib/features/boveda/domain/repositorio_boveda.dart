import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';

abstract interface class RepositorioBoveda {
  Future<List<PeriodoBoveda>> obtenerPeriodos();

  /// Stores a newly opened period and returns it with its id.
  Future<PeriodoBoveda> abrir(PeriodoBoveda periodo);

  /// Saves the closing count of [periodo], or writes an open one back.
  Future<void> guardarCierre(PeriodoBoveda periodo);

  Future<List<RegistroBoveda>> obtenerRegistros();

  Future<RegistroBoveda> crearRegistro(RegistroBoveda registro);

  Future<void> quitarRegistro(String id);
}
