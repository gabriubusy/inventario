import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';

/// What a whole piece of [lote] weighs on average, scaled like its
/// quantity; 0 when it has no whole piece. An open piece counts as one
/// more, so the figure is a little low while one is open.
int pesoPromedioPieza(LoteMarca lote) {
  if (lote.piezas <= 0) return 0;
  final cuantas = lote.piezas + (lote.piezaAbierta ? 1 : 0);
  return dividirRedondeando(lote.cantidad, cuantas);
}
