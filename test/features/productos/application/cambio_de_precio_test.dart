import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/productos/application/cambio_de_precio.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

void main() {
  late ControladorExistencias existencias;
  late CambiadorDePrecio cambiador;

  Producto actual() => existencias.productos.single;

  setUp(() async {
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria(const [
        Producto(
          id: 'm',
          nombre: 'Mortadela',
          categoria: Categoria.embutidos,
          forma: FormaConteo.porKilo,
          minimo: 1000,
          lotes: [
            LoteMarca(
              marca: 'A',
              proveedor: 'P',
              cantidad: 1000,
              precio: 580,
              costo: 450,
            ),
            LoteMarca(marca: 'B', proveedor: 'P', cantidad: 1000, precio: 700),
          ],
        ),
      ]),
    );
    await existencias.cargar();
    cambiador = CambiadorDePrecio(existencias);
  });

  tearDown(() => existencias.dispose());

  test('changes only the price of the chosen brand', () async {
    final cambio = await cambiador.cambiar(
      productoId: 'm',
      marca: 'A',
      proveedor: 'P',
      precio: 683,
    );
    expect(cambio, isNotNull);
    expect(actual().lotes.map((l) => l.precio), [683, 700]);
    expect(actual().lotes.first.costo, 450);
  });

  test('does nothing when the brand does not exist', () async {
    final cambio = await cambiador.cambiar(
      productoId: 'm',
      marca: 'Z',
      proveedor: 'P',
      precio: 683,
    );
    expect(cambio, isNull);
    expect(actual().lotes.map((l) => l.precio), [580, 700]);
  });

  test('undo puts the old price back', () async {
    final cambio = await cambiador.cambiar(
      productoId: 'm',
      marca: 'A',
      proveedor: 'P',
      precio: 683,
    );
    expect(await cambiador.deshacer(cambio!), isTrue);
    expect(actual().lotes.map((l) => l.precio), [580, 700]);
  });

  test('undo is refused when the product changed after', () async {
    final cambio = await cambiador.cambiar(
      productoId: 'm',
      marca: 'A',
      proveedor: 'P',
      precio: 683,
    );
    await cambiador.cambiar(
      productoId: 'm',
      marca: 'B',
      proveedor: 'P',
      precio: 800,
    );
    expect(await cambiador.deshacer(cambio!), isFalse);
    expect(actual().lotes.map((l) => l.precio), [683, 800]);
  });
}
