import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/presentation/pantalla_clientes.dart';
import 'package:inventario/features/salidas/domain/credito_venta.dart';

import '../application/escenario_credito.dart';

void main() {
  final e = EscenarioCredito();

  setUp(() async {
    await e.preparar();
    await e.salidas.cobrar(
      ticketDeDosLineas(),
      efectivo5,
      credito: CreditoVenta(
        clienteId: 'c1',
        vence: e.ahora.subtract(const Duration(days: 4)),
      ),
    );
  });
  tearDown(e.liberar);

  Future<void> mostrar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PantallaClientes(
                    clientes: e.clientes,
                    aBolivares: (d) => d * 887,
                  ),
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
  }

  Future<void> tecla(
    WidgetTester tester,
    LogicalKeyboardKey tecla, {
    LogicalKeyboardKey? con,
  }) async {
    if (con != null) await tester.sendKeyDownEvent(con);
    await tester.sendKeyEvent(tecla);
    if (con != null) await tester.sendKeyUpEvent(con);
    await tester.pumpAndSettle();
  }

  testWidgets('shows what is owed, what is overdue and the customer card', (
    tester,
  ) async {
    await mostrar(tester);
    expect(find.text('Nos deben en total'), findsOneWidget);
    expect(find.text(r'$ 11,90'), findsWidgets);
    expect(find.text('Vencido'), findsOneWidget);
    expect(find.text('Clientes con deuda'), findsOneWidget);
    expect(find.text('de 1 clientes'), findsOneWidget);
    expect(find.text('Abasto La Esquina'), findsWidgets);
    expect(find.text('Vencida hace 4 días'), findsWidgets);
    expect(find.text('V-001'), findsOneWidget);
    expect(find.text('Todavía no ha abonado'), findsOneWidget);
  });

  testWidgets('Alt+P pays all of the oldest sale when the amount is empty', (
    tester,
  ) async {
    await mostrar(tester);
    await tecla(
      tester,
      LogicalKeyboardKey.keyP,
      con: LogicalKeyboardKey.altLeft,
    );
    expect(find.text('Abono de Abasto La Esquina'), findsOneWidget);
    expect(find.textContaining('Se aplica a V-001'), findsOneWidget);
    await tecla(
      tester,
      LogicalKeyboardKey.keyS,
      con: LogicalKeyboardKey.controlLeft,
    );
    expect(e.clientes.deudaDe('c1'), 0);
    expect(find.textContaining('factura pagada'), findsOneWidget);
    expect(find.text('Nadie te debe nada'), findsOneWidget);
  });

  testWidgets('a partial payment shows before and after, and can be undone', (
    tester,
  ) async {
    await mostrar(tester);
    await tecla(
      tester,
      LogicalKeyboardKey.keyP,
      con: LogicalKeyboardKey.altLeft,
    );
    tester.testTextInput.enterText('4');
    await tester.pump();
    expect(find.textContaining(r'$ 11,90 → $ 7,90'), findsOneWidget);
    expect(find.textContaining(r'Entra a la caja  $ 4,00'), findsOneWidget);
    await tecla(
      tester,
      LogicalKeyboardKey.keyS,
      con: LogicalKeyboardKey.controlLeft,
    );
    expect(e.clientes.deudaDe('c1'), 790);
    expect(find.text(r'+$ 4,00'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(e.clientes.deudaDe('c1'), 1190);
  });

  testWidgets('paying more than the sale owes is refused', (tester) async {
    await mostrar(tester);
    await tecla(
      tester,
      LogicalKeyboardKey.keyP,
      con: LogicalKeyboardKey.altLeft,
    );
    tester.testTextInput.enterText('50');
    await tester.pump();
    await tecla(
      tester,
      LogicalKeyboardKey.keyS,
      con: LogicalKeyboardKey.controlLeft,
    );
    expect(find.textContaining('solo debe'), findsOneWidget);
    expect(e.clientes.abonos, isEmpty);
  });

  testWidgets('the customer card has its own Cobrar abono button', (
    tester,
  ) async {
    await mostrar(tester);
    // One in the header, one right next to how much this customer owes.
    expect(find.text('Cobrar abono'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(FilledButton, 'Cobrar abono').last);
    await tester.pumpAndSettle();
    expect(find.text('Abono de Abasto La Esquina'), findsOneWidget);
  });

  testWidgets('Ctrl+N creates a customer that then shows under Todos', (
    tester,
  ) async {
    await mostrar(tester);
    await tecla(
      tester,
      LogicalKeyboardKey.keyN,
      con: LogicalKeyboardKey.controlLeft,
    );
    expect(find.text('Nuevo cliente'), findsWidgets);
    tester.testTextInput.enterText('Carlos Mendoza');
    await tester.pump();
    await tecla(
      tester,
      LogicalKeyboardKey.keyS,
      con: LogicalKeyboardKey.controlLeft,
    );
    expect(e.clientes.todos.map((c) => c.nombre), contains('Carlos Mendoza'));
    expect(find.text('Carlos Mendoza'), findsWidgets);
    expect(find.text('Al día'), findsWidgets);
  });

  testWidgets('Alt+T lists everybody and Esc goes back', (tester) async {
    await e.clientes.crear(const DatosCliente(nombre: 'Carlos Mendoza'));
    await mostrar(tester);
    expect(find.text('Carlos Mendoza'), findsNothing);
    await tecla(
      tester,
      LogicalKeyboardKey.keyT,
      con: LogicalKeyboardKey.altLeft,
    );
    expect(find.text('Carlos Mendoza'), findsOneWidget);
    await tecla(tester, LogicalKeyboardKey.escape);
    expect(find.text('abrir'), findsOneWidget);
  });
}
