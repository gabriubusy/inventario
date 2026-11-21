import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/salidas/domain/peso_promedio_pieza.dart';

void main() {
  test('the average is the lot weight over its pieces', () {
    const lote = LoteMarca(marca: 'A', piezas: 4, cantidad: 17000);
    expect(pesoPromedioPieza(lote), 4250);
  });

  test('an open piece counts as one more', () {
    const lote = LoteMarca(
      marca: 'A',
      piezas: 3,
      piezaAbierta: true,
      cantidad: 12000,
    );
    expect(pesoPromedioPieza(lote), 3000);
  });

  test('without whole pieces there is no average', () {
    const lote = LoteMarca(marca: 'A', piezaAbierta: true, cantidad: 1500);
    expect(pesoPromedioPieza(lote), 0);
  });

  test('the average is rounded to the nearest unit', () {
    const lote = LoteMarca(marca: 'A', piezas: 3, cantidad: 10000);
    expect(pesoPromedioPieza(lote), 3333);
  });
}
