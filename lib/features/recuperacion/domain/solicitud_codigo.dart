/// A recovery code pending verification; kept only in memory, so closing
/// the app mid-flow just means asking for another one.
class SolicitudCodigo {
  const SolicitudCodigo({
    required this.codigo,
    required this.pedidoEl,
    required this.expiraEl,
    this.intentos = 0,
  });

  static const duracion = Duration(minutes: 10);
  static const reenvioMinimo = Duration(seconds: 60);
  static const maximoIntentos = 5;

  final String codigo;
  final DateTime pedidoEl;
  final DateTime expiraEl;
  final int intentos;

  bool expirada(DateTime ahora) => ahora.isAfter(expiraEl);

  SolicitudCodigo conUnIntentoMas() => SolicitudCodigo(
    codigo: codigo,
    pedidoEl: pedidoEl,
    expiraEl: expiraEl,
    intentos: intentos + 1,
  );
}
