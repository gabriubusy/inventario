import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/cierre_dia/application/controlador_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/presentation/pantalla_cierre_dia.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/data/repositorio_compras_en_memoria.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/gastos/data/repositorio_gastos_en_memoria.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';

void main() {
  late ControladorCaja caja;
  late ControladorCierreDia cierre;

  setUp(() {
    final existencias = ControladorExistencias(
      RepositorioProductosEnMemoria([]),
    );
    caja = ControladorCaja(
      RepositorioCajasEnMemoria(),
      RepositorioVentasEnMemoria(),
    );
    cierre = ControladorCierreDia(
      caja: caja,
      movimientos: ControladorMovimientos(RepositorioMovimientosEnMemoria()),
      compras: ControladorCompras(RepositorioComprasEnMemoria(), existencias),
      gastos: ControladorGastos(RepositorioGastosEnMemoria()),
      existencias: existencias,
      aBolivares: (_) => null,
    );
  });

  tearDown(() => cierre.dispose());

  Future<void> mostrar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: PantallaCierreDia(cierre: cierre),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> teclaConControl(
    WidgetTester tester,
    LogicalKeyboardKey t,
  ) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(t);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the three blocks of the day and the side panel', (
    tester,
  ) async {
    await mostrar(tester);
    expect(find.text('Cómo terminó el día'), findsOneWidget);
    for (final grupo in ['DINERO', 'NEGOCIO', 'PENDIENTES']) {
      expect(find.text(grupo), findsOneWidget);
    }
    expect(find.text('Caja · ventas'), findsOneWidget);
    expect(find.text('Ganancia estimada'), findsOneWidget);
    expect(find.text('Para cerrar'), findsOneWidget);
    expect(
      find.text('Lo demás son avisos: no impiden cerrar.'),
      findsOneWidget,
    );
  });

  testWidgets('an open till is listed as still to count', (tester) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    expect(find.text('Sin cerrar'), findsOneWidget);
    expect(find.text('Falta contar la caja'), findsOneWidget);
    expect(find.textContaining(r'$ 20,00 · falta contarla'), findsOneWidget);
  });

  testWidgets('"Cerrar el día" opens the till count and closes it', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar el día'));
    await tester.pumpAndSettle();
    expect(find.text('Cerrar caja'), findsWidgets);
    await tester.enterText(find.widgetWithText(TextField, 'Contado'), '20');
    await teclaConControl(tester, LogicalKeyboardKey.keyS);
    expect(caja.abierta, isNull);
    expect(find.text('Cuadra'), findsWidgets);
    expect(find.text('Caja cuadra'), findsOneWidget);
  });

  testWidgets('Ctrl+S also closes the day', (tester) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await mostrar(tester);
    await teclaConControl(tester, LogicalKeyboardKey.keyS);
    expect(find.widgetWithText(TextField, 'Contado'), findsOneWidget);
  });

  testWidgets('without an open till the button is off', (tester) async {
    await mostrar(tester);
    final boton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Cerrar el día'),
    );
    expect(boton.onPressed, isNull);
    expect(find.text('No hay una caja abierta que contar.'), findsOneWidget);
  });

  testWidgets('Alt+1 counts the till, the first line with an action', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 100, fondoBolivares: 0);
    await mostrar(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Contado'), findsOneWidget);
  });

  testWidgets('a till closed short says how much and offers to look', (
    tester,
  ) async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await caja.cerrar({MedioPago.efectivoDolares: 1900});
    var abrioCaja = false;
    await tester.binding.setSurfaceSize(const Size(1400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: PantallaCierreDia(cierre: cierre, onCaja: () => abrioCaja = true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(r'Faltan $ 1,00 en Efectivo $'), findsOneWidget);
    expect(
      find.text(r'La caja cerró con diferencia · Faltan $ 1,00 en Efectivo $'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Ver').first);
    await tester.pumpAndSettle();
    expect(abrioCaja, isTrue);
  });
}
