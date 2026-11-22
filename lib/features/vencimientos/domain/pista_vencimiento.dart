import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/salidas/domain/modo_venta.dart';
import 'package:inventario/features/salidas/domain/vender.dart';

/// What the sale screen says about expiry under the brand picker.
class PistaVencimiento {
  const PistaVencimiento({
    required this.indice,
    required this.vence,
    required this.dias,
    required this.esLaElegida,
  });

  /// The lot that expires first among those that can be sold.
  final int indice;
  final DateTime vence;
  final int dias;

  /// The chosen lot is that one; else it is another brand.
  final bool esLaElegida;
}

/// A hint when the [elegido] lot is not the one expiring first, or it is
/// but expires within [diasPronto]; null when there is nothing to warn of.
PistaVencimiento? pistaDeVencimiento(
  Producto producto,
  int? elegido,
  ModoVenta? modo,
  DateTime hoy, {
  int diasPronto = 7,
}) {
  final primero = loteQueVenceAntes(producto, modo);
  if (primero == null) return null;
  final vence = producto.lotes[primero].vence!;
  final dias = diasEntre(hoy, vence);
  final esLaElegida = primero == elegido;
  if (esLaElegida) {
    if (dias > diasPronto) return null;
  } else {
    // Another brand with the same date or earlier is no reason to warn.
    final otro = elegido == null ? null : producto.lotes[elegido].vence;
    if (otro != null && !otro.isAfter(vence)) return null;
  }
  return PistaVencimiento(
    indice: primero,
    vence: vence,
    dias: dias,
    esLaElegida: esLaElegida,
  );
}
