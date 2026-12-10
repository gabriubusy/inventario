import 'dart:math';

/// One page of a long list, numbered from 1 for the reader.
class Pagina<T> {
  const Pagina({
    required this.filas,
    required this.numero,
    required this.paginas,
    required this.total,
  });

  /// [numero] is kept inside the pages [todas] really has, so narrowing the
  /// list with a filter can never leave the reader on a page that is gone.
  factory Pagina.de(
    List<T> todas, {
    required int numero,
    int porPagina = Pagina.tamano,
  }) {
    final paginas = todas.isEmpty ? 1 : (todas.length - 1) ~/ porPagina + 1;
    final actual = numero.clamp(1, paginas);
    final desde = (actual - 1) * porPagina;
    return Pagina(
      filas: todas.sublist(desde, min(desde + porPagina, todas.length)),
      numero: actual,
      paginas: paginas,
      total: todas.length,
    );
  }

  static const tamano = 50;

  final List<T> filas;
  final int numero;
  final int paginas;

  /// Rows in the whole list, not just this page.
  final int total;

  bool get hayAnterior => numero > 1;

  bool get haySiguiente => numero < paginas;
}
