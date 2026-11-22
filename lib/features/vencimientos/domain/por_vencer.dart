import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/vencimientos/domain/lote_que_vence.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';

/// Days ahead the list looks, beyond the 7 that raise the home banner.
const diasDeVista = 30;

/// Lots with stock that expire within [dias] days of [hoy] or already
/// have, soonest first. Lots without a date never show.
List<LoteQueVence> porVencer(
  List<Producto> productos,
  DateTime hoy, {
  int dias = diasDeVista,
}) {
  final lotes = <LoteQueVence>[
    for (final producto in productos)
      for (final (i, lote) in producto.lotes.indexed)
        if (lote.tieneExistencia && lote.vence != null)
          LoteQueVence(
            producto: producto,
            indice: i,
            lote: lote,
            vence: lote.vence!,
            dias: diasEntre(hoy, lote.vence!),
          ),
  ];
  return [
    for (final l in lotes)
      if (l.dias <= dias) l,
  ]..sort((a, b) {
    final porFecha = a.vence.compareTo(b.vence);
    return porFecha != 0
        ? porFecha
        : a.producto.nombre.compareTo(b.producto.nombre);
  });
}

/// How many lots are red (expired or within 3 days) and how many amber.
({int rojos, int ambar}) contarVencimientos(List<LoteQueVence> lotes) {
  var rojos = 0;
  var ambar = 0;
  for (final l in lotes) {
    switch (l.nivel) {
      case NivelVencimiento.vencido || NivelVencimiento.urgente:
        rojos++;
      case NivelVencimiento.pronto:
        ambar++;
      case NivelVencimiento.lejano:
        break;
    }
  }
  return (rojos: rojos, ambar: ambar);
}
