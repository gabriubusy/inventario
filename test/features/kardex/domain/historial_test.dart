import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/kardex/domain/filtro_historial.dart';
import 'package:inventario/features/kardex/domain/filtro_kardex.dart';
import 'package:inventario/features/kardex/domain/pagina.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';

void main() {
  final hoy = DateTime(2026, 12, 10, 12);

  Movimiento mov({
    required String producto,
    required String marca,
    int dias = 0,
    TipoMovimiento tipo = TipoMovimiento.venta,
    bool anulada = false,
  }) => Movimiento(
    id: '$producto$marca$dias',
    fecha: hoy.subtract(Duration(days: dias)),
    tipo: tipo,
    productoId: producto,
    producto: producto,
    forma: FormaConteo.porKilo,
    marca: marca,
    cantidad: 1000,
    anulada: anulada,
  );

  group('filtrarHistorial', () {
    test('keeps every product, newest first', () {
      final filas = filtrarHistorial([
        mov(producto: 'Queso', marca: 'Ana', dias: 3),
        mov(producto: 'Jamón', marca: 'Beto'),
      ], hoy: hoy);
      expect([for (final m in filas) m.producto], ['Jamón', 'Queso']);
    });

    test('searches the product ignoring case and accents', () {
      final filas = filtrarHistorial(
        [
          mov(producto: 'Jamón', marca: 'Beto'),
          mov(producto: 'Queso', marca: 'Ana'),
        ],
        texto: 'jamon',
        hoy: hoy,
      );
      expect(filas.single.producto, 'Jamón');
    });

    test('searches the brand too', () {
      final filas = filtrarHistorial(
        [
          mov(producto: 'Jamón', marca: 'Beto'),
          mov(producto: 'Queso', marca: 'Ana'),
        ],
        texto: 'ana',
        hoy: hoy,
      );
      expect(filas.single.producto, 'Queso');
    });

    test('leaves out what is older than the period', () {
      final filas = filtrarHistorial(
        [
          mov(producto: 'Jamón', marca: 'Beto', dias: 10),
          mov(producto: 'Queso', marca: 'Ana', dias: 2),
        ],
        periodo: PeriodoKardex.semana,
        hoy: hoy,
      );
      expect(filas.single.producto, 'Queso');
    });

    test('keeps only the chosen brand', () {
      final filas = filtrarHistorial(
        [
          mov(producto: 'Jamón', marca: 'Beto'),
          mov(producto: 'Queso', marca: 'Ana'),
        ],
        marca: 'ana',
        hoy: hoy,
      );
      expect(filas.single.producto, 'Queso');
    });

    test('leaves out cancelled sales', () {
      final filas = filtrarHistorial([
        mov(producto: 'Jamón', marca: 'Beto', anulada: true),
      ], hoy: hoy);
      expect(filas, isEmpty);
    });
  });

  test('marcasDelHistorial lists each brand once, sorted', () {
    final marcas = marcasDelHistorial([
      mov(producto: 'Queso', marca: 'Beto'),
      mov(producto: 'Jamón', marca: 'Ana'),
      mov(producto: 'Jamón', marca: 'ana'),
    ]);
    expect(marcas, ['Ana', 'Beto']);
  });

  group('Pagina', () {
    test('cuts the list into pages of the given size', () {
      final pagina = Pagina.de([1, 2, 3, 4, 5], numero: 2, porPagina: 2);
      expect(pagina.filas, [3, 4]);
      expect(pagina.paginas, 3);
      expect(pagina.total, 5);
      expect(pagina.hayAnterior, isTrue);
      expect(pagina.haySiguiente, isTrue);
    });

    test('a number past the end lands on the last page', () {
      final pagina = Pagina.de([1, 2, 3], numero: 9, porPagina: 2);
      expect(pagina.numero, 2);
      expect(pagina.filas, [3]);
      expect(pagina.haySiguiente, isFalse);
    });

    test('an empty list is one empty page', () {
      final pagina = Pagina<int>.de(const [], numero: 1);
      expect(pagina.filas, isEmpty);
      expect(pagina.paginas, 1);
      expect(pagina.total, 0);
    });
  });
}
