import 'package:inventario/core/texto.dart';
import 'package:inventario/features/kardex/domain/filtro_kardex.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';

/// Movements of every product, newest first, kept when they match the text
/// (product or brand), the period and the brand. Cancelled sales gave their
/// goods back, so they are left out as in one product's kardex.
List<Movimiento> filtrarHistorial(
  List<Movimiento> movimientos, {
  String texto = '',
  PeriodoKardex periodo = PeriodoKardex.todo,
  String? marca,
  required DateTime hoy,
}) {
  final buscado = normalizarParaBusqueda(texto);
  bool coincide(Movimiento m) =>
      buscado.isEmpty ||
      normalizarParaBusqueda(m.producto).contains(buscado) ||
      normalizarParaBusqueda(m.marca).contains(buscado);
  return [
    for (final m in movimientos)
      if (!m.anulada &&
          coincide(m) &&
          periodo.incluye(m.fecha, hoy) &&
          (marca == null || esDeMarca(m.marca, marca)))
        m,
  ]..sort((a, b) => b.fecha.compareTo(a.fecha));
}

/// Every brand the history mentions, in alphabetical order, for the filter.
List<String> marcasDelHistorial(List<Movimiento> movimientos) {
  final marcas = <String, String>{};
  for (final m in movimientos) {
    if (m.marca.isEmpty) continue;
    marcas.putIfAbsent(normalizarParaBusqueda(m.marca), () => m.marca);
  }
  return marcas.values.toList()..sort();
}
