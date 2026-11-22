/// The three blocks of the end-of-day list, top to bottom.
enum GrupoCierre {
  dinero('DINERO'),
  negocio('NEGOCIO'),
  pendientes('PENDIENTES');

  const GrupoCierre(this.titulo);

  final String titulo;
}
