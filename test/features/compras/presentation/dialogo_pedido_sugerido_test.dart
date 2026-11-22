import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/data/repositorio_compras_en_memoria.dart';
import 'package:inventario/features/compras/presentation/mostrar_pedido.dart';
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

  Future<void> abrir(WidgetTester tester, List<Producto> productos) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1400));
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria(productos),
    );
    await existencias.cargar();
    compras = ControladorCompras(
      RepositorioComprasEnMemoria(),
      existencias,
      tasaDeHoy: () => 88623,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => mostrarPedido(
                context,
                compras: compras,
                existencias: existencias,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> guardar(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('shows one block per supplier and registers one order each', (
    tester,
  ) async {
    await abrir(tester, [
      _producto('Carne', 'Frigorífico 1'),
      _producto('Salchicha', 'Don Amando'),
    ]);
    expect(find.text('Frigorífico 1'), findsOneWidget);
    expect(find.text('Don Amando'), findsOneWidget);
    expect(find.text('Guardar 2 pedidos'), findsOneWidget);
    await guardar(tester);
    expect(compras.compras.map((c) => c.proveedor).toSet(), {
      'Frigorífico 1',
      'Don Amando',
    });
    expect(find.text('Guardar 2 pedidos'), findsNothing);
    expect(find.textContaining('2 pedidos registrados'), findsOneWidget);
  });

  testWidgets('unticking a line leaves it out and updates the button', (
    tester,
  ) async {
    await abrir(tester, [
      _producto('Carne', 'Frigorífico 1'),
      _producto('Salchicha', 'Don Amando'),
    ]);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    expect(find.text('Guardar pedido'), findsOneWidget);
    await guardar(tester);
    expect(compras.compras.single.proveedor, 'Frigorífico 1');
  });

  testWidgets('does not register while a product has no supplier', (
    tester,
  ) async {
    await abrir(tester, [_producto('Carne', '')]);
    expect(find.textContaining('Nadie trae estos productos'), findsOneWidget);
    await guardar(tester);
    expect(compras.compras, isEmpty);
    expect(find.textContaining('Elige el proveedor'), findsOneWidget);
  });

  testWidgets('a missing cost stops the order until it is typed', (
    tester,
  ) async {
    await abrir(tester, [_producto('Carne', 'Frigorífico 1', costo: null)]);
    await guardar(tester);
    expect(compras.compras, isEmpty);
    final costo = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Costo',
    );
    await tester.enterText(costo, '4,50');
    await tester.pump();
    await guardar(tester);
    expect(compras.compras, hasLength(1));
    // 20 kg at 4,50.
    expect(compras.compras.single.total, 9000);
  });

  testWidgets('with nothing to restock the blank order opens', (tester) async {
    await abrir(tester, [
      const Producto(
        id: 'x',
        nombre: 'Bien surtido',
        categoria: Categoria.carnes,
        forma: FormaConteo.porKilo,
        minimo: 1000,
        lotes: [LoteMarca(marca: 'P', proveedor: 'A', cantidad: 5000)],
      ),
    ]);
    expect(find.text('Registrar pedido'), findsOneWidget);
  });
}
