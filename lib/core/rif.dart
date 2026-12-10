/// Venezuelan RIF: a kind letter (V, E, J, P or G) and nine digits, however
/// it is written ("J-30123456-7", "j301234567", "J 30123456 7").
bool rifValido(String texto) => _patron.hasMatch(_limpiar(texto));

/// "J-30123456-7" from anything [rifValido] accepts; other text is left as is.
String formatearRif(String texto) {
  final limpio = _limpiar(texto);
  if (!_patron.hasMatch(limpio)) return texto.trim();
  return '${limpio[0]}-${limpio.substring(1, 9)}-${limpio[9]}';
}

String _limpiar(String texto) =>
    texto.replaceAll(RegExp(r'[\s().\-]'), '').toUpperCase();

final _patron = RegExp(r'^[VEJPG]\d{9}$');
