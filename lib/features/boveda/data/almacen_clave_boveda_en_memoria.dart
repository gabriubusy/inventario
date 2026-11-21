import 'package:inventario/features/boveda/domain/almacen_clave_boveda.dart';

/// For tests; lost when the app closes.
class AlmacenClaveBovedaEnMemoria implements AlmacenClaveBoveda {
  AlmacenClaveBovedaEnMemoria([this._huella]);

  String? _huella;

  @override
  Future<String?> leerHuella() async => _huella;

  @override
  Future<void> guardarHuella(String huella) async => _huella = huella;
}
