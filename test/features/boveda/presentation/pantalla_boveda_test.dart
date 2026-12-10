import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/core/huella_clave.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/application/controlador_acceso_boveda.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/application/estado_acceso_boveda.dart';
import 'package:inventario/features/boveda/data/almacen_clave_boveda_en_memoria.dart';
import 'package:inventario/features/boveda/data/repositorio_boveda_en_memoria.dart';
import 'package:inventario/features/boveda/domain/clave_boveda.dart';
import 'package:inventario/features/boveda/presentation/pantalla_boveda.dart';

void main() {
  late ControladorAccesoBoveda acceso;
  late ControladorBoveda boveda;

  setUp(() {
    acceso = ControladorAccesoBoveda(
      // One round only: the real count would slow every test.
      AlmacenClaveBovedaEnMemoria(HuellaClave.crearAhora('123456', rondas: 1)),
    );
    boveda = ControladorBoveda(RepositorioBovedaEnMemoria());
  });

  tearDown(() {
    acceso.dispose();
    boveda.dispose();
  });

  Future<void> mostrar(
    WidgetTester tester, {
    required bool dentro,
    VoidCallback? onPagarProveedor,
  }) async {
    await tester.runAsync(() async {
      await acceso.cargar();
      if (dentro) await acceso.entrar(ClaveBoveda.tryParse('123456')!);
    });
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PantallaBoveda(
                    acceso: acceso,
                    boveda: boveda,
                    onPagarProveedor: onPagarProveedor,
                  ),
                ),
              ),
              child: const Text('Ir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ir'));
    await tester.pumpAndSettle();
  }

  Future<void> conTecla(
    WidgetTester tester,
    LogicalKeyboardKey tecla, {
    bool alt = false,
    bool control = false,
  }) async {
    if (alt) await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(tecla);
    if (alt) await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('it asks for the password before showing anything', (
    tester,
  ) async {
    await mostrar(tester, dentro: false);
    expect(find.text('Escribe la contraseña de 6 dígitos'), findsOneWidget);
    expect(find.text('Debería haber ahora'), findsNothing);
  });

  testWidgets('a closed vault opens with the cash there is', (tester) async {
    await mostrar(tester, dentro: true);
    await tester.enterText(find.widgetWithText(TextField, 'Efectivo \$'), '20');
    await tester.tap(find.widgetWithText(FilledButton, 'Abrir bóveda'));
    await tester.pumpAndSettle();
    expect(find.text('Debería haber ahora'), findsOneWidget);
    expect(find.text(r'$ 20,00'), findsWidgets);
  });

  testWidgets('Alt+A puts money in and Ctrl+S registers it', (tester) async {
    await boveda.abrir({MedioPago.efectivoDolares: 2000});
    await mostrar(tester, dentro: true);
    await conTecla(tester, LogicalKeyboardKey.keyA, alt: true);
    expect(find.text('Mover dinero de la bóveda'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, r'Monto en $'), '5');
    await conTecla(tester, LogicalKeyboardKey.keyS, control: true);
    expect(find.text('Mover dinero de la bóveda'), findsNothing);
    expect(boveda.saldosDe(boveda.abierto!)[MedioPago.efectivoDolares], 2500);
  });

  testWidgets('payroll is one amount that comes off the vault', (tester) async {
    await boveda.abrir({MedioPago.efectivoDolares: 100000});
    await mostrar(tester, dentro: true);
    await conTecla(tester, LogicalKeyboardKey.keyN, alt: true);
    expect(find.text('Pagar nómina'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextField, 'Monto total de la nómina'),
      '480',
    );
    await conTecla(tester, LogicalKeyboardKey.keyS, control: true);
    expect(
      boveda.saldosDe(boveda.abierto!)[MedioPago.efectivoDolares],
      100000 - 48000,
    );
    expect(find.textContaining('Nómina · Quincena'), findsOneWidget);
  });

  testWidgets('payroll is never paid through the card terminal', (
    tester,
  ) async {
    await boveda.abrir({MedioPago.efectivoDolares: 100000});
    await mostrar(tester, dentro: true);
    await conTecla(tester, LogicalKeyboardKey.keyN, alt: true);
    final enDialogo = find.descendant(
      of: find.byType(Dialog),
      matching: find.text('Punto de venta'),
    );
    expect(enDialogo, findsNothing);
    await conTecla(tester, LogicalKeyboardKey.digit4, alt: true);
    await tester.enterText(
      find.widgetWithText(TextField, 'Monto total de la nómina'),
      '480',
    );
    await conTecla(tester, LogicalKeyboardKey.keyS, control: true);
    expect(
      boveda.saldosDe(boveda.abierto!)[MedioPago.efectivoDolares],
      100000 - 48000,
    );
  });

  testWidgets('it does not let more out than there is', (tester) async {
    await boveda.abrir({MedioPago.efectivoDolares: 1000});
    await mostrar(tester, dentro: true);
    await conTecla(tester, LogicalKeyboardKey.keyQ, alt: true);
    await tester.enterText(find.widgetWithText(TextField, r'Monto en $'), '50');
    await conTecla(tester, LogicalKeyboardKey.keyS, control: true);
    expect(find.textContaining('solo hay'), findsOneWidget);
    expect(boveda.saldosDe(boveda.abierto!)[MedioPago.efectivoDolares], 1000);
  });

  testWidgets('Alt+P opens the supplier payments', (tester) async {
    var abiertas = 0;
    await boveda.abrir({MedioPago.efectivoDolares: 1000});
    await mostrar(tester, dentro: true, onPagarProveedor: () => abiertas++);
    expect(find.text('Pagar proveedor'), findsOneWidget);
    await conTecla(tester, LogicalKeyboardKey.keyP, alt: true);
    expect(abiertas, 1);
  });

  testWidgets('leaving the screen locks the vault again', (tester) async {
    await mostrar(tester, dentro: true);
    expect(acceso.estado, isA<BovedaDesbloqueada>());
    await conTecla(tester, LogicalKeyboardKey.escape);
    expect(find.text('Ir'), findsOneWidget);
    expect(acceso.estado, isA<BovedaBloqueada>());
  });
}
