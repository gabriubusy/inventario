import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/salidas/domain/vender.dart';
import 'package:inventario/features/vencimientos/domain/pista_vencimiento.dart';

void main() {
  final hoy = DateTime(2026, 11, 22);
  DateTime en(int dias) => DateTime(2026, 11, 22 + dias);

  Producto producto(List<LoteMarca> lotes) => Producto(
    id: 'q',
    nombre: 'Queso',
    categoria: Categoria.carnes,
    forma: FormaConteo.porKilo,
    minimo: 1000,
    lotes: lotes,
  );

  LoteMarca lote(String marca, {DateTime? vence, int cantidad = 5000}) =>
      LoteMarca(marca: marca, cantidad: cantidad, vence: vence);

  group('loteQueVenceAntes', () {
    test('is the earliest date among lots that can be sold', () {
      final queso = producto([
        lote('A', vence: en(9)),
        lote('B', vence: en(4)),
        lote('C', vence: en(1), cantidad: 0),
      ]);
      expect(loteQueVenceAntes(queso, null), 1);
    });

    test('is null when no lot has a date', () {
      expect(loteQueVenceAntes(producto([lote('A')]), null), isNull);
    });
  });

  group('loteSugerido con vencimientos', () {
    test('offers the lot that expires first even with less stock', () {
      final queso = producto([
        lote('A', vence: en(9), cantidad: 9000),
        lote('B', vence: en(4), cantidad: 2000),
      ]);
      expect(loteSugerido(queso, null), 1);
    });

    test('keeps the most stock rule when the dates are equal', () {
      final queso = producto([
        lote('A', vence: en(4), cantidad: 2000),
        lote('B', vence: en(4), cantidad: 9000),
      ]);
      expect(loteSugerido(queso, null), 1);
    });

    test('keeps the old rule when no lot has a date', () {
      final queso = producto([
        lote('A', cantidad: 2000),
        lote('B', cantidad: 9000),
      ]);
      expect(loteSugerido(queso, null), 1);
    });

    test('a lot with a date goes before one without', () {
      final queso = producto([
        lote('A', cantidad: 9000),
        lote('B', vence: en(40), cantidad: 1000),
      ]);
      expect(loteSugerido(queso, null), 1);
    });
  });

  group('pistaDeVencimiento', () {
    test('warns when the chosen brand is not the one expiring first', () {
      final queso = producto([
        lote('A', vence: en(20)),
        lote('B', vence: en(4)),
      ]);
      final pista = pistaDeVencimiento(queso, 0, null, hoy)!;
      expect(pista.indice, 1);
      expect(pista.dias, 4);
      expect(pista.esLaElegida, isFalse);
    });

    test('says "this one" when it is first and expires within 7 days', () {
      final queso = producto([
        lote('A', vence: en(5)),
        lote('B', vence: en(20)),
      ]);
      final pista = pistaDeVencimiento(queso, 0, null, hoy)!;
      expect(pista.esLaElegida, isTrue);
      expect(pista.dias, 5);
    });

    test('stays quiet when the first one is far away and chosen', () {
      final queso = producto([
        lote('A', vence: en(20)),
        lote('B', vence: en(30)),
      ]);
      expect(pistaDeVencimiento(queso, 0, null, hoy), isNull);
    });

    test('stays quiet when the other brand expires on the same day', () {
      final queso = producto([
        lote('A', vence: en(5)),
        lote('B', vence: en(5)),
      ]);
      expect(pistaDeVencimiento(queso, 1, null, hoy), isNull);
    });

    test('stays quiet when no lot has a date', () {
      expect(pistaDeVencimiento(producto([lote('A')]), 0, null, hoy), isNull);
    });
  });
}
