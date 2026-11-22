import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/filtro_estado.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/margen_de_lote.dart';
import 'package:inventario/features/productos/domain/producto.dart';

LoteMarca lote({int? precio, int? costo}) =>
    LoteMarca(marca: 'M', cantidad: 1000, precio: precio, costo: costo);

Producto producto(List<LoteMarca> lotes) => Producto(
  id: 'p',
  nombre: 'P',
  categoria: Categoria.carnes,
  forma: FormaConteo.porKilo,
  minimo: 0,
  lotes: lotes,
);

void main() {
  group('margenDeLote', () {
    test('is the profit over the selling price in hundredths of a percent', () {
      expect(margenDeLote(lote(precio: 580, costo: 450)), 2241);
      expect(margenDeLote(lote(precio: 1000, costo: 850)), 1500);
    });

    test('is negative when selling below cost', () {
      expect(margenDeLote(lote(precio: 400, costo: 500)), -2500);
    });

    test('does not exist without a price, a cost or with a price of 0', () {
      expect(margenDeLote(lote(costo: 450)), isNull);
      expect(margenDeLote(lote(precio: 580)), isNull);
      expect(margenDeLote(lote(precio: 0, costo: 450)), isNull);
    });
  });

  group('esMargenBajo', () {
    test('is true only under 15 %', () {
      expect(esMargenBajo(1499), isTrue);
      expect(esMargenBajo(1500), isFalse);
      expect(esMargenBajo(-100), isTrue);
    });

    test('is false when there is no margin', () {
      expect(esMargenBajo(null), isFalse);
    });
  });

  group('margenMasBajo', () {
    test('takes the lowest of the brands that have one', () {
      final p = producto([
        lote(precio: 1000, costo: 500),
        lote(precio: 1000, costo: 950),
        lote(precio: 1000),
      ]);
      expect(margenMasBajo(p), 500);
    });

    test('is null when no brand has price and cost', () {
      expect(margenMasBajo(producto([lote(precio: 1000)])), isNull);
      expect(margenMasBajo(producto(const [])), isNull);
    });
  });

  group('subidaDeCosto', () {
    test('is the rise over the last cost', () {
      expect(subidaDeCosto(450, 530), 1778);
      expect(subidaDeCosto(500, 400), -2000);
    });

    test('is null without an earlier cost', () {
      expect(subidaDeCosto(null, 530), isNull);
      expect(subidaDeCosto(0, 530), isNull);
    });
  });

  group('alertaDeCosto', () {
    test('alerts above 10 % and not at exactly 10 %', () {
      expect(alertaDeCosto(450, 495), isFalse);
      expect(alertaDeCosto(450, 496), isTrue);
    });

    test('does not alert on a drop or without an earlier cost', () {
      expect(alertaDeCosto(450, 300), isFalse);
      expect(alertaDeCosto(null, 900), isFalse);
    });
  });

  group('precioSugerido', () {
    test('keeps the margin the brand had, to the cent', () {
      final sugerido = precioSugerido(
        precio: 580,
        costoAnterior: 450,
        costoNuevo: 530,
      );
      expect(sugerido, 683);
      expect(
        margenSobrePrecio(precio: sugerido!, costo: 530),
        closeTo(margenSobrePrecio(precio: 580, costo: 450)!, 30),
      );
    });

    test('is null when the old margin was not positive', () {
      expect(
        precioSugerido(precio: 450, costoAnterior: 450, costoNuevo: 530),
        isNull,
      );
    });
  });

  test('the Margen bajo filter keeps products with a low margin', () {
    final bajo = producto([lote(precio: 1000, costo: 950)]);
    final alto = producto([lote(precio: 1000, costo: 500)]);
    final sinCosto = producto([lote(precio: 1000)]);
    expect(FiltroEstado.margenBajo.admite(bajo), isTrue);
    expect(FiltroEstado.margenBajo.admite(alto), isFalse);
    expect(FiltroEstado.margenBajo.admite(sinCosto), isFalse);
  });
}
