/// How urgent an expiry date is; lists sort by this order.
enum NivelVencimiento {
  vencido,

  /// Expires in [diasUrgente] days or fewer.
  urgente,

  /// Expires in [diasPronto] days or fewer.
  pronto,
  lejano;

  static const diasUrgente = 3;
  static const diasPronto = 7;

  /// [dias] is whole days left; negative once expired.
  static NivelVencimiento deDias(int dias) {
    if (dias < 0) return vencido;
    if (dias <= diasUrgente) return urgente;
    if (dias <= diasPronto) return pronto;
    return lejano;
  }

  /// Red in the interface: expired or about to.
  bool get esRojo => this == vencido || this == urgente;
}
