import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/application/controlador_pedido_sugerido.dart';
import 'package:inventario/features/compras/data/repositorio_compras_en_memoria.dart';
import 'package:inventario/features/compras/domain/pedido_sugerido.dart';
import 'package:inventario/features/compras/domain/resultados_pedido_sugerido.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

Producto _producto(String id, String proveedor, {int? costo = 450}) => Producto(
  id: id,
  nombre: id,
  categoria: Categoria.carnes,
  forma: FormaConteo.porKilo,
  minimo: 10000,
  lotes: [
    LoteMarca(marca: 'Propia', proveedor: proveedor, cantidad: 0, costo: costo),
  ],
);

void main() {
  late ControladorExistencias existencias;
  late ControladorCompras compras;
  int? tasa = 88623;

  Future<ControladorPedidoSugerido> armar(List<Producto> productos) async {
    tasa = 88623;
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria(productos),
    );
    await existencias.cargar();
    compras = ControladorCompras(
      RepositorioComprasEnMemoria(),
      existencias,
      tasaDeHoy: () => tasa,
    );
    return ControladorPedidoSugerido(
      compras,
      sugerirPedido(existencias.porReponer),
    );
  }

  Future<ResultadoPedidoSugerido> registrar(
    ControladorPedidoSugerido c, {
    bool credito = true,
    int? dias = 15,
    MedioPago medio = MedioPago.efectivoDolares,
  }) => c.registrar(credito: credito, dias: dias, medio: medio);

  test('registers one pending order per supplier', () async {
    final c = await armar([
      _producto('a', 'Frigorífico 1'),
      _producto('b', 'Don Amando'),
      _producto('c', 'Frigorífico 1'),
    ]);
    expect(c.pedidosPorHacer, 2);
    final hechos = (await registrar(c) as PedidosRegistrados).compras;
    expect(hechos.map((x) => x.proveedor), ['Frigorífico 1', 'Don Amando']);
    expect(hechos.first.lineas, hasLength(2));
    expect(compras.pendientes, hasLength(2));
    expect(c.grupos, isEmpty);
  });

  test('a line unticked stays out of the order', () async {
    final c = await armar([_producto('a', 'P'), _producto('b', 'P')]);
    c.editarLinea('p', 1, (l) => l.copyWith(incluida: false));
    final compra = (await registrar(c) as PedidosRegistrados).compras.single;
    expect(compra.lineas.map((l) => l.producto), ['a']);
  });

  test('edited amount and cost reach the order', () async {
    final c = await armar([_producto('a', 'P')]);
    c.editarLinea('p', 0, (l) => l.copyWith(cantidad: 5000, costo: 400));
    final compra = (await registrar(c) as PedidosRegistrados).compras.single;
    expect(compra.lineas.single.cantidad, 5000);
    expect(compra.total, 2000);
  });

  test('refuses while a group has no supplier', () async {
    final c = await armar([_producto('a', '')]);
    expect(await registrar(c), isA<PedidoIncompleto>());
    expect(compras.compras, isEmpty);
    c.ponerProveedor(claveSinProveedor, 'Nuevo');
    expect(await registrar(c), isA<PedidosRegistrados>());
    expect(compras.compras.single.proveedor, 'Nuevo');
  });

  test('refuses a line without cost and registers nothing', () async {
    final c = await armar([
      _producto('a', 'P'),
      _producto('b', 'Q', costo: null),
    ]);
    expect(await registrar(c), isA<PedidoIncompleto>());
    expect(compras.compras, isEmpty);
  });

  test('refuses cash in bolivares without today rate', () async {
    final c = await armar([_producto('a', 'P')]);
    tasa = null;
    final resultado = await registrar(
      c,
      credito: false,
      medio: MedioPago.efectivoBolivares,
    );
    expect(resultado, isA<PedidoSinTasa>());
  });

  test('with nothing ticked there is no order', () async {
    final c = await armar([_producto('a', 'P')]);
    c.editarLinea('p', 0, (l) => l.copyWith(incluida: false));
    expect(await registrar(c), isA<PedidoSinLineas>());
  });

  test('undo takes all the orders back', () async {
    final c = await armar([_producto('a', 'P'), _producto('b', 'Q')]);
    final hechos = (await registrar(c) as PedidosRegistrados).compras;
    expect(await compras.deshacerCompras(hechos), isTrue);
    expect(compras.compras, isEmpty);
  });

  test('knows when a supplier was last ordered from', () async {
    final c = await armar([_producto('a', 'P')]);
    expect(c.ultimoPedidoA('P'), isNull);
    await registrar(c);
    expect(compras.ultimoPedidoA('p'), isNotNull);
  });
}
