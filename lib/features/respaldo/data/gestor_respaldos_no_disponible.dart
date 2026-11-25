import 'package:inventario/features/respaldo/domain/archivo_respaldo.dart';
import 'package:inventario/features/respaldo/domain/gestor_respaldos.dart';
import 'package:inventario/features/respaldo/domain/resultado_respaldo.dart';

/// The browser build: there is no file to copy, so it only says so.
class GestorRespaldosNoDisponible implements GestorRespaldos {
  const GestorRespaldosNoDisponible();

  @override
  bool get disponible => false;

  @override
  Future<ResultadoRespaldo> respaldar(
    String carpeta, {
    required DateTime fecha,
    String prefijo = 'inventario',
    String? contrasena,
  }) async => const RespaldoNoDisponibleAqui();

  @override
  Future<List<ArchivoRespaldo>> enCarpeta(String carpeta) async => const [];

  @override
  Future<bool> estaProtegido(String archivo) async => false;

  @override
  Future<bool> copiarA(String ruta, String carpeta) async => false;

  @override
  Future<String?> carpetaPredeterminada() async => null;

  @override
  Future<void> quitarSobrantes(
    String carpeta, {
    required String prefijo,
    required int conservar,
  }) async {}

  @override
  Future<ResultadoRespaldo> prepararRestauracion(
    String archivo, {
    required DateTime fecha,
    String? contrasena,
    String? contrasenaCopia,
  }) async => const RespaldoNoDisponibleAqui();

  @override
  void cerrarApp() {}
}
