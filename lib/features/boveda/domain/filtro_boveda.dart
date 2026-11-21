import 'package:inventario/features/caja/domain/movimiento_caja.dart';

/// Which of the vault's movements the list shows.
enum FiltroBoveda {
  todos('Todos'),
  entra('Entra'),
  sale('Sale'),
  nomina('Nómina');

  const FiltroBoveda(this.etiqueta);

  final String etiqueta;

  bool acepta(MovimientoCaja movimiento) => switch (this) {
    todos => true,
    entra =>
      movimiento.tipo != TipoMovimientoCaja.apertura &&
          movimiento.montos.values.any((m) => m > 0),
    sale => movimiento.montos.values.any((m) => m < 0),
    nomina => movimiento.tipo == TipoMovimientoCaja.nomina,
  };
}
