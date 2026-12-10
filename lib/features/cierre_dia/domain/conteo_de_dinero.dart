import 'package:inventario/core/medio_pago.dart';

/// Where the count of a till or a vault period stands today.
sealed class ConteoDeDinero {
  const ConteoDeDinero();
}

/// Nothing opened or closed today.
class SinPeriodoHoy extends ConteoDeDinero {
  const SinPeriodoHoy();
}

/// Open and still to be counted; [debe] is what should be there, in dollar
/// hundredths at today's rate.
class PeriodoPorContar extends ConteoDeDinero {
  const PeriodoPorContar({required this.debe});

  final int debe;
}

/// Counted today. [diferencias] holds what each way of paying was off by,
/// in hundredths of its currency and signed (negative is missing); a way
/// that matched is not in it, so an empty map means it all squares.
class PeriodoContado extends ConteoDeDinero {
  const PeriodoContado({this.diferencias = const {}});

  final Map<MedioPago, int> diferencias;

  bool get cuadra => diferencias.isEmpty;
}

/// What each way of paying was counted off by, signed; the ones that
/// matched are left out, and one never counted is taken as zero.
Map<MedioPago, int> diferenciasDeConteo(
  Map<MedioPago, int> esperado,
  Map<MedioPago, int> contado,
) {
  final diferencias = <MedioPago, int>{};
  for (final medio in MedioPago.values) {
    if (!esperado.containsKey(medio) && !contado.containsKey(medio)) continue;
    final diferencia = (contado[medio] ?? 0) - (esperado[medio] ?? 0);
    if (diferencia != 0) diferencias[medio] = diferencia;
  }
  return diferencias;
}
