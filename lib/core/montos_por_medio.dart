import 'package:inventario/core/medio_pago.dart';

/// "medio=monto;…", how amounts by way of paying are kept as one text so a
/// new way of paying needs no new column.
String textoDeMontos(Map<MedioPago, int> montos) => [
  for (final MapEntry(key: medio, value: monto) in montos.entries)
    '${medio.name}=$monto',
].join(';');

/// The reverse of [textoDeMontos]; unknown ways or damaged pairs are skipped.
Map<MedioPago, int> montosDeTexto(String texto) {
  final medios = MedioPago.values.asNameMap();
  final montos = <MedioPago, int>{};
  for (final par in texto.split(';')) {
    final partes = par.split('=');
    if (partes.length != 2) continue;
    final medio = medios[partes[0]];
    final monto = int.tryParse(partes[1]);
    if (medio != null && monto != null) montos[medio] = monto;
  }
  return montos;
}
