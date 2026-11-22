import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/compras/domain/pedido_sugerido.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

Producto _kilo(
  String id, {
  required int hay,
  int minimo = 20000,
  String proveedor = 'Frigorífico 1',
  int? costo = 450,
  List<LoteMarca>? lotes,
}) => Producto(
  id: id,
  nombre: id,
  categoria: Categoria.carnes,
  forma: FormaConteo.porKilo,
  minimo: minimo,
  lotes:
      lotes ??
      [
        LoteMarca(
          marca: 'Propia',
          proveedor: proveedor,
          cantidad: hay,
          costo: costo,
        ),
      ],
);

void main() {
  test('asks for what is missing to reach twice the minimum', () {
    final pedido = sugerirPedido([_kilo('molida', hay: 5000)]);
    final linea = pedido.grupos.single.lineas.single;
    expect(linea.cantidad, 35000);
    expect(linea.piezas, 0);
    expect(linea.costo, 450);
    expect(linea.subtotal, 15750);
  });

  test('a sold-out product asks for twice its minimum', () {
    final pedido = sugerirPedido([_kilo('molida', hay: 0)]);
    expect(pedido.grupos.single.lineas.single.cantidad, 40000);
  });

  test('groups by supplier ignoring case and accents, keeping the order', () {
    final pedido = sugerirPedido([
      _kilo('a', hay: 0, proveedor: 'Frigorífico 1'),
      _kilo('b', hay: 0, proveedor: 'Don Amando'),
      _kilo('c', hay: 0, proveedor: 'frigorifico 1'),
    ]);
    expect(pedido.grupos.map((g) => g.proveedor), [
      'Frigorífico 1',
      'Don Amando',
    ]);
    expect(pedido.grupos.first.lineas.map((l) => l.producto.id), ['a', 'c']);
    expect(pedido.lineas, 3);
  });

  test('products without supplier go last in their own group', () {
    final pedido = sugerirPedido([
      _kilo('a', hay: 0, proveedor: ''),
      _kilo('b', hay: 0, proveedor: 'Don Amando'),
    ]);
    expect(pedido.grupos.map((g) => g.clave), [
      'don amando',
      claveSinProveedor,
    ]);
    expect(pedido.grupos.last.sinProveedor, isTrue);
  });

  test('restocks the lot with a supplier, the one with most stock', () {
    final producto = _kilo(
      'x',
      hay: 0,
      lotes: const [
        LoteMarca(marca: 'Sin dueño', cantidad: 9000),
        LoteMarca(marca: 'Poca', proveedor: 'A', cantidad: 100, costo: 300),
        LoteMarca(marca: 'Mucha', proveedor: 'B', cantidad: 800, costo: 500),
      ],
    );
    final linea = sugerirPedido([producto]).grupos.single.lineas.single;
    expect(linea.lote.marca, 'Mucha');
    expect(linea.costo, 500);
  });

  test('a lot without cost is suggested with cost 0, not complete', () {
    final linea = sugerirPedido([_kilo('x', hay: 0, costo: null)])
        .grupos
        .single
        .lineas
        .single;
    expect(linea.costo, 0);
    expect(linea.completa, isFalse);
  });

  test('a product with no lots is reported apart', () {
    final sin = _kilo('sin', hay: 0, lotes: const []);
    final pedido = sugerirPedido([sin]);
    expect(pedido.grupos, isEmpty);
    expect(pedido.sinMarca, [sin]);
  });

  test('pieces products ask for pieces and their usual weight', () {
    const queso = Producto(
      id: 'q',
      nombre: 'Queso',
      categoria: Categoria.quesos,
      forma: FormaConteo.piezasYKilos,
      minimo: 5,
      lotes: [
        LoteMarca(
          marca: 'Propia',
          proveedor: 'A',
          piezas: 2,
          cantidad: 4000,
          costo: 800,
        ),
      ],
    );
    final linea = sugerirPedido([queso]).grupos.single.lineas.single;
    // 2 x 5 - 2 pieces, at 2 kg each.
    expect(linea.piezas, 8);
    expect(linea.cantidad, 16000);
    expect(linea.subtotal, 12800);
  });

  test('the subtotal of a group counts only the ticked lines', () {
    final grupo = sugerirPedido([_kilo('a', hay: 0), _kilo('b', hay: 0)])
        .grupos
        .single;
    final sinB = grupo.copyWith(
      lineas: [grupo.lineas[0], grupo.lineas[1].copyWith(incluida: false)],
    );
    expect(sinB.subtotal, grupo.lineas[0].subtotal);
    expect(grupo.subtotal, grupo.lineas[0].subtotal * 2);
  });
}
