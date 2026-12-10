import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/proveedores/domain/agregar_marca.dart';

void main() {
  Producto producto(List<LoteMarca> lotes) => Producto(
    id: 'a',
    nombre: 'Queso',
    categoria: Categoria.quesos,
    forma: FormaConteo.porKilo,
    minimo: 0,
    lotes: lotes,
  );

  const existente = LoteMarca(
    marca: 'Marca A',
    proveedor: 'Distribuidora 1',
    cantidad: 500,
  );

  test('a brand new to this product is added empty', () {
    final resultado = conMarcaAgregada(
      producto([existente]),
      proveedor: 'Distribuidora 2',
      marca: 'Marca B',
    );
    expect(resultado, isNotNull);
    expect(resultado!.lotes, hasLength(2));
    final nuevo = resultado.lotes.last;
    expect(nuevo.marca, 'Marca B');
    expect(nuevo.proveedor, 'Distribuidora 2');
    expect(nuevo.cantidad, 0);
    expect(nuevo.piezas, 0);
    expect(nuevo.precio, isNull);
    expect(nuevo.costo, isNull);
  });

  test('the same brand and supplier, written any way, is refused', () {
    expect(
      conMarcaAgregada(
        producto([existente]),
        proveedor: 'distribuidora 1',
        marca: 'marca a',
      ),
      isNull,
    );
  });

  test('the same brand from a different supplier is not a duplicate', () {
    expect(
      conMarcaAgregada(
        producto([existente]),
        proveedor: 'Distribuidora 2',
        marca: 'Marca A',
      ),
      isNotNull,
    );
  });

  test('productoTieneMarca matches ignoring case and accents', () {
    expect(
      productoTieneMarca(
        producto([existente]),
        proveedor: 'DISTRIBUIDORA 1',
        marca: 'MARCA A',
      ),
      isTrue,
    );
    expect(
      productoTieneMarca(
        producto([existente]),
        proveedor: 'Distribuidora 1',
        marca: 'Marca Z',
      ),
      isFalse,
    );
  });
}
