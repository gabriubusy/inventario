/// What the owner does by hand with the vault's money.
enum TipoRegistroBoveda {
  agregar('Agregar', 1),
  quitar('Quitar', -1),
  nomina('Nómina', -1);

  const TipoRegistroBoveda(this.etiqueta, this.signo);

  final String etiqueta;

  /// 1 when money comes in, −1 when it goes out.
  final int signo;
}
