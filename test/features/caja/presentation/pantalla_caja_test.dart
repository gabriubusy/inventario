import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/caja/presentation/pantalla_caja.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';

void main() {
  late ControladorCaja caja;

  setUp(() {
    caja = ControladorCaja(
      RepositorioCajasEnMemoria(),
      RepositorioVentasEnMemoria(),
    );
  });

  tearDown(() {
    caja.dispose();
  });

  Future<void> mostrar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: PantallaCaja(caja: caja),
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

  testWidgets('opening shows the cash there should be', (tester) async {
    await mostrar(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Efectivo en dólares'),
      '20',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Abrir caja'));
    await tester.pumpAndSettle();
    expect(find.text('Debería haber ahora'), findsOneWidget);
    expect(find.text(r'$ 20,00'), findsWidgets);
  });

  testWidgets('Ctrl+S closes with the count and tells the difference', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyS);
    // Nothing comes prefilled: closing without counting is refused.
    expect(find.text('Sin contar'), findsOneWidget);
    await conControl(tester, LogicalKeyboardKey.keyS);
    expect(caja.abierta, isNotNull);
    expect(find.textContaining('Cuenta y escribe'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Contado'), '19');
    await tester.pump();
    expect(find.text(r'Faltan $ 1,00'), findsOneWidget);
    await conControl(tester, LogicalKeyboardKey.keyS);
    expect(caja.abierta, isNull);
    expect(find.text('Abrir la caja de hoy'), findsOneWidget);
  });

  testWidgets('the closing stays on screen, not just in a snackbar', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyS);
    await tester.enterText(find.widgetWithText(TextField, 'Contado'), '19');
    await conControl(tester, LogicalKeyboardKey.keyS);
    // The snackbar itself closes on its own (persist: false); the card does
    // not, so the cashier can still see how the till closed afterwards.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    // Distinct from the "Caja cerrada" title and the snackbar, which closes
    // on its own and leaves this card as the lasting record.
    expect(find.textContaining('Caja cerrada ·'), findsOneWidget);
    expect(find.text('Contado: \$ 19,00'), findsOneWidget);
    expect(find.text('Faltan \$ 1,00'), findsOneWidget);
  });

  testWidgets('a close can be undone from its notice', (tester) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyS);
    await tester.enterText(find.widgetWithText(TextField, 'Contado'), '20');
    await conControl(tester, LogicalKeyboardKey.keyS);
    expect(caja.abierta, isNull);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(caja.abierta, isNotNull);
  });

  testWidgets('while closing, each amount shows where it comes from', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyS);
    await tester.enterText(find.widgetWithText(TextField, 'Contado'), '19');
    await tester.pumpAndSettle();
    expect(find.text(r'Faltan $ 1,00'), findsOneWidget);
    // The shortfall can be hunted without closing the window.
    await tester.tap(find.text('Ver de dónde sale (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Apertura · Fondo de caja'), findsOneWidget);
    expect(find.text(r'+$ 20,00'), findsOneWidget);
  });

  testWidgets('after closing, the difference can still be looked into', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await conControl(tester, LogicalKeyboardKey.keyS);
    await tester.enterText(find.widgetWithText(TextField, 'Contado'), '19');
    await conControl(tester, LogicalKeyboardKey.keyS);
    expect(find.text(r'Debería: $ 20,00'), findsOneWidget);
    await tester.tap(find.text('Ver de dónde sale (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Apertura · Fondo de caja'), findsOneWidget);
  });
}
