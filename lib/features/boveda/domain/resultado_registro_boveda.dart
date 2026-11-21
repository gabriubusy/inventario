import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';

sealed class ResultadoRegistroBoveda {
  const ResultadoRegistroBoveda();
}

class RegistroBovedaGuardado extends ResultadoRegistroBoveda {
  const RegistroBovedaGuardado(this.registro);

  final RegistroBoveda registro;
}

/// There is no open period to write into.
class BovedaSinAbrir extends ResultadoRegistroBoveda {
  const BovedaSinAbrir();
}

/// Taking out more than there is of that way of paying.
class BovedaSinSaldo extends ResultadoRegistroBoveda {
  const BovedaSinSaldo({required this.medio, required this.hay});

  final MedioPago medio;

  /// In hundredths of the currency of [medio].
  final int hay;
}
