import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/proveedores/domain/renombrar_marca.dart';

void main() {
  Producto producto(String id, List<LoteMarca> lotes) => Producto(
    id: id,
    nombre: 'Queso $id',
    categoria: Categoria.quesos,
    forma: FormaConteo.porKilo,
    minimo: 0,
    lotes: lotes,
  );

  const marcaA = LoteMarca(
    marca: 'Marca A',
    proveedor: 'Distribuidora 1',
    cantidad: 500,
  );
  const marcaB = LoteMarca(
    marca: 'Marca B',
    proveedor: 'Distribuidora 1',
    cantidad: 300,
  );
  const deOtro = LoteMarca(
    marca: 'Marca A',
    proveedor: 'Distribuidora 2',
    cantidad: 800,
  );

  test('every product with that lot is renamed', () {
    final cambios = productosConMarcaRenombrada(
      [
        producto('a', [marcaA, deOtro]),
        producto('b', [marcaA]),
        producto('c', [deOtro]),
      ],
      proveedor: 'Distribuidora 1',
      marcaVieja: 'Marca A',
      marcaNueva: 'Marca Nueva',
    );
    expect(cambios, hasLength(2));
    expect(cambios[0].despues.lotes, [
      marcaA.copyWith(marca: 'Marca Nueva'),
      deOtro,
    ]);
    expect(cambios[1].despues.lotes, [marcaA.copyWith(marca: 'Marca Nueva')]);
  });

  test('a brand nobody carries changes nothing', () {
    expect(
      productosConMarcaRenombrada(
        [
          producto('a', [marcaA]),
        ],
        proveedor: 'Distribuidora 1',
        marcaVieja: 'Marca Z',
        marcaNueva: 'Marca Nueva',
      ),
      isEmpty,
    );
  });

  test('clashing with a different lot of the same supplier is refused', () {
    expect(
      marcaNuevaChoca(
        [
          producto('a', [marcaA, marcaB]),
        ],
        proveedor: 'Distribuidora 1',
        marcaVieja: 'Marca A',
        marcaNueva: 'Marca B',
      ),
      isTrue,
    );
  });

  test('fixing the brand\'s own accents or case is not a clash', () {
    expect(
      marcaNuevaChoca(
        [
          producto('a', [marcaA]),
        ],
        proveedor: 'Distribuidora 1',
        marcaVieja: 'marca a',
        marcaNueva: 'Marca A',
      ),
      isFalse,
    );
  });

  test('the new name only clashes within the same supplier', () {
    // "Marca A" also exists, but from a different supplier: renaming
    // Distribuidora 1's own "Marca A" to that name is not a clash there.
    expect(
      marcaNuevaChoca(
        [
          producto('a', [marcaB, deOtro]),
        ],
        proveedor: 'Distribuidora 1',
        marcaVieja: 'Marca B',
        marcaNueva: 'Marca A',
      ),
      isFalse,
    );
  });
}
