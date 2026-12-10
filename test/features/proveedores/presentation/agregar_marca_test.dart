import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/data/repositorio_compras_en_memoria.dart';
import 'package:inventario/features/incidencias/application/controlador_incidencias.dart';
import 'package:inventario/features/incidencias/data/repositorio_incidencias_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/proveedores/application/controlador_proveedores.dart';
import 'package:inventario/features/proveedores/data/repositorio_proveedores_en_memoria.dart';
import 'package:inventario/features/proveedores/domain/proveedor.dart';
import 'package:inventario/features/proveedores/presentation/pantalla_proveedores.dart';

void main() {
  late ControladorExistencias existencias;
  late ControladorProveedores controlador;

  setUp(() async {
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria(const [
        Producto(
          id: 'q',
          nombre: 'Queso blanco duro',
          categoria: Categoria.quesos,
          forma: FormaConteo.porKilo,
          minimo: 5000,
          lotes: [
            LoteMarca(
              marca: 'Marca A',
              proveedor: 'Distribuidora 1',
              cantidad: 4200,
            ),
          ],
        ),
        Producto(
          id: 'm',
          nombre: 'Carne molida',
          categoria: Categoria.carnes,
          forma: FormaConteo.porKilo,
          minimo: 8000,
        ),
      ]),
    );
    await existencias.cargar();
    controlador = ControladorProveedores(
      RepositorioProveedoresEnMemoria(const [
        Proveedor(id: 'v1', nombre: 'Distribuidora 1'),
      ]),
      existencias,
    );
    await controlador.cargar();
  });

  tearDown(() {
    controlador.dispose();
    existencias.dispose();
  });

  Future<void> mostrar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: PantallaProveedores(
          controlador: controlador,
          existencias: existencias,
          compras: ControladorCompras(
            RepositorioComprasEnMemoria(),
            existencias,
          ),
          incidencias: ControladorIncidencias(
            RepositorioIncidenciasEnMemoria(),
            existencias,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> conControl(WidgetTester tester, LogicalKeyboardKey t) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(t);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  LoteMarca? loteDe(String productoId, String marca) {
    for (final lote
        in existencias.productos.firstWhere((p) => p.id == productoId).lotes) {
      if (lote.marca == marca) return lote;
    }
    return null;
  }

  testWidgets('Ctrl+M adds an empty brand to the chosen product', (
    tester,
  ) async {
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyM);
    expect(find.text('Agregar marca de Distribuidora 1'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Producto'),
      'molida',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ListTile, 'Carne molida'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Marca'),
      'Marca Nueva',
    );
    await conControl(tester, LogicalKeyboardKey.keyS);
    expect(find.text('Marca agregada'), findsOneWidget);
    final lote = loteDe('m', 'Marca Nueva');
    expect(lote, isNotNull);
    expect(lote!.proveedor, 'Distribuidora 1');
    expect(lote.cantidad, 0);
    expect(find.text('Marca Nueva'), findsWidgets);
  });

  testWidgets('Deshacer takes the just-added brand back off', (tester) async {
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyM);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Producto'),
      'molida',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ListTile, 'Carne molida'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Marca'),
      'Marca Nueva',
    );
    await conControl(tester, LogicalKeyboardKey.keyS);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(loteDe('m', 'Marca Nueva'), isNull);
  });

  testWidgets('the same brand this supplier already has is refused', (
    tester,
  ) async {
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyM);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Producto'),
      'Queso',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ListTile, 'Queso blanco duro'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Marca'),
      'marca a',
    );
    await conControl(tester, LogicalKeyboardKey.keyS);
    expect(find.textContaining('ya tiene una marca'), findsOneWidget);
  });
}
