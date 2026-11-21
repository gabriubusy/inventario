import 'package:inventario/features/boveda/domain/almacen_clave_boveda.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlmacenClaveBovedaPreferencias implements AlmacenClaveBoveda {
  AlmacenClaveBovedaPreferencias([SharedPreferencesAsync? preferencias])
    : _preferencias = preferencias ?? SharedPreferencesAsync();

  static const _clave = 'boveda.clave.huella';

  final SharedPreferencesAsync _preferencias;

  @override
  Future<String?> leerHuella() => _preferencias.getString(_clave);

  @override
  Future<void> guardarHuella(String huella) =>
      _preferencias.setString(_clave, huella);
}
