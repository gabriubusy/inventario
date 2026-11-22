/// "28/11/2026": the way dates are typed and shown in forms.
String formatearFechaNumerica(DateTime fecha) =>
    '${_dos(fecha.day)}/${_dos(fecha.month)}/${fecha.year}';

String _dos(int n) => n.toString().padLeft(2, '0');

final _patron = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{4})$');

/// A real calendar day written as dd/mm/aaaa (also with - or .); null when
/// it is not one, e.g. "31/02/2026".
DateTime? leerFechaNumerica(String texto) {
  final partes = _patron.firstMatch(texto.trim());
  if (partes == null) return null;
  final dia = int.parse(partes.group(1)!);
  final mes = int.parse(partes.group(2)!);
  final anio = int.parse(partes.group(3)!);
  final fecha = DateTime(anio, mes, dia);
  if (fecha.day != dia || fecha.month != mes || fecha.year != anio) return null;
  return fecha;
}
