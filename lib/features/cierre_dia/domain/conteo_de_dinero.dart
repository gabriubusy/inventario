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

/// Counted today; [diferencias] is how many ways of paying did not match.
class PeriodoContado extends ConteoDeDinero {
  const PeriodoContado({required this.diferencias});

  final int diferencias;
}

/// How many ways of paying were counted differently from what there
/// should have been; one that was not counted at all counts as zero.
int diferenciasDeConteo(
  Map<MedioPago, int> esperado,
  Map<MedioPago, int> contado,
) {
  final medios = {...esperado.keys, ...contado.keys};
  return medios
      .where((medio) => (esperado[medio] ?? 0) != (contado[medio] ?? 0))
      .length;
}
