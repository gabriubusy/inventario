import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';
import 'package:inventario/features/vencimientos/domain/por_vencer.dart';

void main() {
  final hoy = DateTime(2026, 11, 22, 15, 30);
  DateTime en(int dias) => DateTime(2026, 11, 22 + dias);

  Producto producto(String nombre, List<LoteMarca> lotes) => Producto(
    id: nombre,
    nombre: nombre,
    categoria: Categoria.carnes,
    forma: FormaConteo.porKilo,
    minimo: 1000,
    lotes: lotes,
  );

  LoteMarca lote(String marca, {DateTime? vence, int cantidad = 5000}) =>
      LoteMarca(marca: marca, cantidad: cantidad, vence: vence);

  group('NivelVencimiento', () {
    test('splits the days into expired, red, amber and far', () {
      expect(NivelVencimiento.deDias(-1), NivelVencimiento.vencido);
      expect(NivelVencimiento.deDias(0), NivelVencimiento.urgente);
      expect(NivelVencimiento.deDias(3), NivelVencimiento.urgente);
      expect(NivelVencimiento.deDias(4), NivelVencimiento.pronto);
      expect(NivelVencimiento.deDias(7), NivelVencimiento.pronto);
      expect(NivelVencimiento.deDias(8), NivelVencimiento.lejano);
    });
  });

  group('porVencer', () {
    test('lists lots with stock soonest first, expired ones on top', () {
      final lista = porVencer([
        producto('Queso', [lote('A', vence: en(6)), lote('B', vence: en(18))]),
        producto('Carne', [lote('C', vence: en(2))]),
        producto('Leche', [lote('D', vence: en(-2))]),
      ], hoy);
      expect(lista.map((l) => l.lote.marca), ['D', 'C', 'A', 'B']);
      expect(lista.map((l) => l.dias), [-2, 2, 6, 18]);
      expect(lista.first.nivel, NivelVencimiento.vencido);
    });

    test('skips lots without a date, without stock or too far away', () {
      final lista = porVencer([
        producto('Queso', [
          lote('A'),
          lote('B', vence: en(1), cantidad: 0),
          lote('C', vence: en(31)),
          lote('D', vence: en(30)),
        ]),
      ], hoy);
      expect(lista.map((l) => l.lote.marca), ['D']);
    });

    test('counts a lot that expires today as 0 days, whatever the hour', () {
      final lista = porVencer([
        producto('Queso', [lote('A', vence: en(0))]),
      ], hoy);
      expect(lista.single.dias, 0);
    });

    test('keeps the position of the lot in its product', () {
      final lista = porVencer([
        producto('Queso', [lote('A'), lote('B', vence: en(2))]),
      ], hoy);
      expect(lista.single.indice, 1);
    });

    test('counts red lots (expired or 3 days) apart from amber ones', () {
      final lista = porVencer([
        producto('Queso', [
          lote('A', vence: en(-1)),
          lote('B', vence: en(3)),
          lote('C', vence: en(5)),
          lote('D', vence: en(20)),
        ]),
      ], hoy);
      final cuenta = contarVencimientos(lista);
      expect(cuenta.rojos, 2);
      expect(cuenta.ambar, 1);
    });
  });
}
