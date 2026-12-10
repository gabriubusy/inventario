import 'package:flutter/material.dart';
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
          lotes: [
            LoteMarca(
              marca: 'Marca A',
              proveedor: 'Distribuidora 1',
              cantidad: 1000,
            ),
          ],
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

  List<String> marcasDe(String productoId) => [
    for (final lote
        in existencias.productos.firstWhere((p) => p.id == productoId).lotes)
      lote.marca,
  ];

  Finder lapiz(String marca) => find.byTooltip('Renombrar $marca');

  testWidgets('the pencil renames the brand on every product that has it', (
    tester,
  ) async {
    await mostrar(tester);
    await tester.tap(lapiz('Marca A'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Marca'),
      'Marca Renombrada',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Marca renombrada'), findsOneWidget);
    expect(marcasDe('q'), ['Marca Renombrada']);
    expect(marcasDe('m'), ['Marca Renombrada']);
  });

  testWidgets('Deshacer puts the old name back on every product', (
    tester,
  ) async {
    await mostrar(tester);
    await tester.tap(lapiz('Marca A'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Marca'),
      'Marca Renombrada',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(marcasDe('q'), ['Marca A']);
    expect(marcasDe('m'), ['Marca A']);
  });
}
