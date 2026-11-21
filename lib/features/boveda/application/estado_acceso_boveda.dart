/// Where the vault's door stands.
sealed class EstadoAccesoBoveda {
  const EstadoAccesoBoveda();
}

/// Not read yet.
class AccesoBovedaSinLeer extends EstadoAccesoBoveda {
  const AccesoBovedaSinLeer();
}

/// No password was ever set: the first visit makes one.
class BovedaSinClave extends EstadoAccesoBoveda {
  const BovedaSinClave();
}

/// Waiting for the password; [esperaHasta] is set while attempts are
/// refused after too many wrong ones.
class BovedaBloqueada extends EstadoAccesoBoveda {
  const BovedaBloqueada({this.incorrecta = false, this.esperaHasta});

  final bool incorrecta;
  final DateTime? esperaHasta;
}

/// The password is being checked.
class BovedaVerificando extends EstadoAccesoBoveda {
  const BovedaVerificando();
}

class BovedaDesbloqueada extends EstadoAccesoBoveda {
  const BovedaDesbloqueada();
}
