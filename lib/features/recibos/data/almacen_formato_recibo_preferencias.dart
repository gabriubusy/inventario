import 'package:inventario/features/recibos/domain/almacen_formato_recibo.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the receipt paper on this computer, by enum name.
class AlmacenFormatoReciboPreferencias implements AlmacenFormatoRecibo {
  AlmacenFormatoReciboPreferencias([SharedPreferencesAsync? preferencias])
    : _preferencias = preferencias ?? SharedPreferencesAsync();

  static const _clave = 'recibo.formato';

  final SharedPreferencesAsync _preferencias;

  @override
  Future<FormatoRecibo> leer() async {
    final nombre = await _preferencias.getString(_clave);
    return FormatoRecibo.values.where((f) => f.name == nombre).firstOrNull ??
        FormatoRecibo.termico80;
  }

  @override
  Future<void> guardar(FormatoRecibo formato) =>
      _preferencias.setString(_clave, formato.name);
}
