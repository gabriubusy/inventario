import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/kardex/domain/pagina.dart';
import 'package:inventario/features/kardex/presentation/fila_historial.dart';
import 'package:inventario/features/kardex/presentation/fila_kardex.dart';
import 'package:inventario/features/kardex/presentation/pantalla_kardex.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

void main() {
  final ahora = DateTime(2026, 10, 27, 12);
  late ControladorExistencias existencias;
  late ControladorMovimientos movimientos;

  Movimiento mov(TipoMovimiento tipo, int horas, int cantidad, String nota) =>
      Movimiento(
        id: '$tipo$horas',
        fecha: ahora.subtract(Duration(hours: horas)),
        tipo: tipo,
        productoId: 'm',
        producto: 'Carne molida',
        forma: FormaConteo.porKilo,
        marca: 'Propia',
        cantidad: cantidad,
        nota: nota,
      );

  setUp(() async {
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria(const [
        Producto(
          id: 'm',
          nombre: 'Carne molida',
          categoria: Categoria.carnes,
          forma: FormaConteo.porKilo,
          minimo: 8000,
          lotes: [LoteMarca(marca: 'Propia', cantidad: 3400)],
        ),
      ]),
    );
    await existencias.cargar();
    movimientos = ControladorMovimientos(
      RepositorioMovimientosEnMemoria([
        mov(TipoMovimiento.entrada, 4, 5000, ''),
        mov(TipoMovimiento.venta, 3, 1200, ''),
        mov(TipoMovimiento.merma, 1, 400, 'Recorte'),
      ]),
      ahora: () => ahora,
    );
    await movimientos.cargar();
  });

  tearDown(() {
    movimientos.dispose();
    existencias.dispose();
  });

  Future<void> mostrar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: PantallaKardex(
          movimientos: movimientos,
          existencias: existencias,
          productoId: 'm',
        ),
      ),
    );
  }

  testWidgets('lists every movement with the balance after it', (tester) async {
    await mostrar(tester);
    expect(find.byType(FilaKardex), findsNWidgets(3));
    expect(find.text('Propia · Recorte'), findsOneWidget);
    expect(find.text('3,8 kg'), findsWidgets);
    expect(find.text('5 kg'), findsWidgets);
  });

  testWidgets('Alt+4 shows only the losses', (tester) async {
    await mostrar(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(find.byType(FilaKardex), findsOneWidget);
  });

  group('without a product', () {
    Future<void> mostrarTodo(
      WidgetTester tester, {
      ControladorMovimientos? historial,
    }) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: TemaApp.claro(),
          home: PantallaKardex(
            movimientos: historial ?? movimientos,
            existencias: existencias,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the whole history instead of a blank screen', (
      tester,
    ) async {
      await mostrarTodo(tester);
      expect(find.text('Historial de movimientos'), findsOneWidget);
      expect(find.byType(FilaHistorial), findsNWidgets(3));
      expect(find.text('3 movimientos'), findsOneWidget);
    });

    testWidgets('the search filters the rows', (tester) async {
      await mostrarTodo(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Buscar producto o marca'),
        'nada de esto',
      );
      await tester.pumpAndSettle();
      expect(find.byType(FilaHistorial), findsNothing);
      expect(find.text('Sin movimientos con estos filtros'), findsOneWidget);
    });

    testWidgets('pages through a long history', (tester) async {
      final largo = ControladorMovimientos(
        RepositorioMovimientosEnMemoria([
          for (var i = 0; i < Pagina.tamano + 5; i++)
            mov(TipoMovimiento.venta, i, 100 + i, 'n$i'),
        ]),
        ahora: () => ahora,
      );
      addTearDown(largo.dispose);
      await largo.cargar();
      await mostrarTodo(tester, historial: largo);
      expect(find.byType(FilaHistorial), findsNWidgets(Pagina.tamano));
      expect(find.text('Página 1 de 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Siguiente (Alt+→)'));
      await tester.pumpAndSettle();
      expect(find.byType(FilaHistorial), findsNWidgets(5));
      expect(find.text('Página 2 de 2'), findsOneWidget);
    });

    testWidgets('a row opens that product history', (tester) async {
      await mostrarTodo(tester);
      await tester.tap(find.byType(FilaHistorial).first);
      await tester.pumpAndSettle();
      expect(find.text('Historial · Carne molida'), findsOneWidget);
      expect(find.byType(FilaKardex), findsWidgets);
    });
  });
}
