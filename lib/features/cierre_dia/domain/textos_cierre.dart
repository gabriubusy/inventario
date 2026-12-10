import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/textos_dinero.dart';

/// "1 pedido" / "2 pedidos".
String cuantos(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';

/// "Faltan $ 1,00 en Efectivo $ · Sobran 200,00 Bs en Pago móvil", so a
/// difference says how much it is and where, not just that there is one.
String textoDiferencias(Map<MedioPago, int> diferencias) => [
  for (final MapEntry(key: medio, value: diferencia) in diferencias.entries)
    '${textoDiferencia(diferencia, medio.moneda)} en ${medio.etiqueta}',
].join(' · ');
