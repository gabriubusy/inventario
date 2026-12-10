import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';

/// "$ 12,40" or "12,40 Bs" in the currency of [moneda].
String textoEnMoneda(int centimos, Moneda moneda) => switch (moneda) {
  Moneda.dolares => formatearDolares(centimos),
  Moneda.bolivares => formatearBolivares(centimos),
};

/// Like [textoEnMoneda] with its sign: "+$ 6,50", "−1.800,00 Bs".
String textoConSigno(int centimos, Moneda moneda) {
  final signo = centimos < 0 ? '−' : '+';
  return '$signo${textoEnMoneda(centimos.abs(), moneda)}';
}

/// "Cuadra", "Faltan Bs 120,00" or "Sobran $ 1,50" for a count that did
/// not match what there should have been.
String textoDiferencia(int diferencia, Moneda moneda) => switch (diferencia) {
  0 => 'Cuadra',
  < 0 => 'Faltan ${textoEnMoneda(-diferencia, moneda)}',
  _ => 'Sobran ${textoEnMoneda(diferencia, moneda)}',
};
