import 'package:inventario/features/respaldo/domain/archivo_respaldo.dart';
import 'package:inventario/features/respaldo/domain/resultado_respaldo.dart';

/// Copies all the shop's data (database and photos) to one file and puts
/// such a file back.
abstract interface class GestorRespaldos {
  /// False in the browser build, which has no file system.
  bool get disponible;

  /// Writes a `.inventario` file into [carpeta], named after [fecha];
  /// protected with [contrasena] when given.
  Future<ResultadoRespaldo> respaldar(
    String carpeta, {
    required DateTime fecha,
    String prefijo = 'inventario',
    String? contrasena,
  });

  /// The backups in [carpeta], newest first.
  Future<List<ArchivoRespaldo>> enCarpeta(String carpeta);

  /// Copies the backup file [ruta] into [carpeta]; false when that folder
  /// is missing or cannot be written.
  Future<bool> copiarA(String ruta, String carpeta);

  /// A folder in the user's documents for backups made on their own,
  /// created if it is missing; null when there is none to offer.
  Future<String?> carpetaPredeterminada();

  /// Deletes the oldest backups in [carpeta] named with [prefijo], keeping
  /// the newest [conservar]. Others (the user's own) are never touched.
  Future<void> quitarSobrantes(
    String carpeta, {
    required String prefijo,
    required int conservar,
  });

  /// Whether [archivo] is protected with a password.
  Future<bool> estaProtegido(String archivo);

  /// Saves a copy of what there is now next to [archivo] (protected with
  /// [contrasenaCopia] if given), then leaves it ready to replace everything
  /// on the next start; [contrasena] opens a protected [archivo].
  Future<ResultadoRespaldo> prepararRestauracion(
    String archivo, {
    required DateTime fecha,
    String? contrasena,
    String? contrasenaCopia,
  });

  /// Closes the app so the restore can finish when it opens again.
  void cerrarApp();
}
