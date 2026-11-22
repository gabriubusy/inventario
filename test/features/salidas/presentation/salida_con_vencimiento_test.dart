import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';
import 'package:inventario/features/salidas/presentation/dialogo_salida.dart';

void main() {
  late ControladorExistencias existencias;
  late ControladorSalidas salidas;

  setUp(() async {
    final hoy = DateTime.now();
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria([
        Producto(
          id: 'p1',
          nombre: 'Queso blanco duro',
          categoria: Categoria.quesos,
          forma: FormaConteo.porKilo,
          minimo: 1000,
          lotes: [
            const LoteMarca(marca: 'Don Amando', cantidad: 14200, precio: 800),
            LoteMarca(
              marca: 'Frigorífico 1',
              cantidad: 6000,
              precio: 840,
              vence: DateTime(hoy.year, hoy.month, hoy.day + 5),
            ),
          ],
        ),
      ]),
    );
    await existencias.cargar();
    salidas = ControladorSalidas(
      existencias,
      movimientos: ControladorMovimientos(RepositorioMovimientosEnMemoria()),
      tasaDeHoy: () => 4000,
    );
  });

  tearDown(() {
    salidas.dispose();
    existencias.dispose();
  });

  Future<void> abrirConQueso(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                mostrarDialogoSalida(
                  context,
                  salidas: salidas,
                  existencias: existencias,
                  aBolivares: (dolares) => dolares * 40,
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('Queso');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
  }

  testWidgets('offers the brand that expires first and says so', (
    tester,
  ) async {
    await abrirConQueso(tester);
    expect(find.textContaining('Esta vence primero · 5 días'), findsOneWidget);
  });

  testWidgets('says another brand expires first when it is changed', (
    tester,
  ) async {
    await abrirConQueso(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(find.textContaining('Otra vence primero · 5 días'), findsOneWidget);
  });
}
