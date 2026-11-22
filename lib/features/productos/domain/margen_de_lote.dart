import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

/// 100 % in the hundredths of a percent used here (1800 is 18 %).
const _cien = 10000;

/// A margin under this share of the selling price is flagged (15 %).
const margenBajo = 1500;

/// A cost rising by more than this (10 %) over the last one raises an alert.
const subidaDeCostoAlertable = 1000;

/// Profit over the selling price, in hundredths of a percent, from a price
/// and cost in dollar hundredths. Null without either or with a price of 0.
int? margenDeLote(LoteMarca lote) {
  final precio = lote.precio;
  final costo = lote.costo;
  if (precio == null || costo == null) return null;
  return margenSobrePrecio(precio: precio, costo: costo);
}

/// Same as [margenDeLote] from a known price and cost; null if price is 0.
int? margenSobrePrecio({required int precio, required int costo}) {
  if (precio <= 0) return null;
  return dividirRedondeando((precio - costo) * _cien, precio);
}

/// True when [margen] is known and under [margenBajo].
bool esMargenBajo(int? margen) => margen != null && margen < margenBajo;

/// The lowest margin among the brands that have one; null if none does.
/// It uses each brand's own price, also when the product has presentations.
int? margenMasBajo(Producto producto) {
  int? bajo;
  for (final lote in producto.lotes) {
    final margen = margenDeLote(lote);
    if (margen != null && (bajo == null || margen < bajo)) bajo = margen;
  }
  return bajo;
}

/// Rise of [nuevo] over [anterior] in hundredths of a percent; negative if it
/// went down. Null when there is no earlier cost to compare with.
int? subidaDeCosto(int? anterior, int nuevo) {
  if (anterior == null || anterior <= 0) return null;
  return dividirRedondeando((nuevo - anterior) * _cien, anterior);
}

/// True when the cost rose by more than [subidaDeCostoAlertable].
bool alertaDeCosto(int? anterior, int nuevo) =>
    anterior != null &&
    anterior > 0 &&
    (nuevo - anterior) * _cien > subidaDeCostoAlertable * anterior;

/// The price that keeps the margin the brand had at [costoAnterior] once the
/// cost is [costoNuevo], to the cent. Null if it can't be worked out.
int? precioSugerido({
  required int precio,
  required int costoAnterior,
  required int costoNuevo,
}) {
  if (precio <= 0 || costoAnterior <= 0 || costoAnterior >= precio) {
    return null;
  }
  return dividirRedondeando(costoNuevo * precio, costoAnterior);
}

/// "18 %" from hundredths of a percent, rounded to a whole number.
String textoPorcentaje(int centesimas) =>
    '${dividirRedondeando(centesimas, 100)} %';
