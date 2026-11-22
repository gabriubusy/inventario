import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/data/repositorio_abonos_en_memoria.dart';
import 'package:inventario/features/clientes/data/repositorio_clientes_en_memoria.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';
import 'package:inventario/features/salidas/domain/credito_venta.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/resultado_cobro.dart';
import 'package:inventario/features/salidas/domain/venta.dart';
import 'package:inventario/features/salidas/presentation/dialogo_cobro.dart';

void main() {
  late ControladorClientes clientes;
  List<PagoVenta>? pagos;
  CreditoVenta? credito;
  var cobradoNormal = false;

  Future<void> abrir(WidgetTester tester) async {
    pagos = null;
    credito = null;
    cobradoNormal = false;
    clientes = ControladorClientes(
      RepositorioClientesEnMemoria(const [
        Cliente(id: 'c1', nombre: 'Abasto La Esquina'),
        Cliente(id: 'c2', nombre: 'Carlos Mendoza'),
      ]),
      RepositorioAbonosEnMemoria(),
      RepositorioVentasEnMemoria(),
    );
    await clientes.cargar();
    addTearDown(clientes.dispose);
    await tester.binding.setSurfaceSize(const Size(1280, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: DialogoCobro(
            total: 9600,
            tasa: 96470,
            medioInicial: MedioPago.efectivoDolares,
            clientes: clientes,
            onCobrar: (p) async {
              cobradoNormal = true;
              return VentaCobrada(
                Venta(fecha: DateTime(2026), total: 9600, pagos: p),
              );
            },
            onCobrarACredito: (p, c) async {
              pagos = p;
              credito = c;
              return VentaCobrada(
                Venta(
                  fecha: DateTime(2026),
                  total: 9600,
                  pagos: p,
                  clienteId: c.clienteId,
                  credito: 7600,
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> conTecla(
    WidgetTester tester,
    LogicalKeyboardKey modificador,
    LogicalKeyboardKey tecla,
  ) async {
    await tester.sendKeyDownEvent(modificador);
    await tester.sendKeyEvent(tecla);
    await tester.sendKeyUpEvent(modificador);
    await tester.pumpAndSettle();
  }

  Future<void> escribir(WidgetTester tester, String texto) async {
    tester.testTextInput.enterText(texto);
    await tester.pump();
  }

  Future<void> enter(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> alCredito(WidgetTester tester) =>
      conTecla(tester, LogicalKeyboardKey.altLeft, LogicalKeyboardKey.digit7);

  testWidgets('without customers the window offers no credit', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: DialogoCobro(
            total: 9600,
            tasa: 96470,
            medioInicial: MedioPago.efectivoDolares,
            onCobrar: (p) async => const CobroIncompleto(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('A crédito'), findsNothing);
  });

  testWidgets('Alt+7 shows the customers and what stays owed', (tester) async {
    await abrir(tester);
    await alCredito(tester);
    expect(find.text('Abasto La Esquina'), findsOneWidget);
    expect(find.text('Carlos Mendoza'), findsOneWidget);
    expect(find.text('Entra a la caja ahora'), findsOneWidget);
    expect(find.text('Queda por cobrar'), findsOneWidget);
    expect(find.text('Cobrar a crédito'), findsOneWidget);
    // No initial payment: the whole ticket stays owed.
    expect(find.text(r'$ 96,00'), findsWidgets);
  });

  testWidgets('picking a customer and an initial payment charges on credit', (
    tester,
  ) async {
    await abrir(tester);
    await alCredito(tester);
    await escribir(tester, 'aba');
    await enter(tester);
    await escribir(tester, '20');
    expect(find.text(r'$ 76,00'), findsWidgets);
    await conTecla(
      tester,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.keyS,
    );
    expect(cobradoNormal, isFalse);
    expect(pagos, [
      const PagoVenta(medio: MedioPago.efectivoDolares, monto: 2000),
    ]);
    expect(credito?.clienteId, 'c1');
    final dias = credito!.vence.difference(clientes.hoy).inDays;
    expect(dias, inInclusiveRange(14, 15));
  });

  testWidgets('nothing is charged until a customer is chosen', (tester) async {
    await abrir(tester);
    await alCredito(tester);
    await conTecla(
      tester,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.keyS,
    );
    expect(credito, isNull);
    expect(cobradoNormal, isFalse);
  });

  testWidgets('the due days can be changed', (tester) async {
    await abrir(tester);
    await alCredito(tester);
    await escribir(tester, 'carlos');
    await enter(tester);
    await tester.enterText(find.widgetWithText(TextField, '15'), '30');
    await tester.pump();
    await conTecla(
      tester,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.keyS,
    );
    expect(credito?.clienteId, 'c2');
    expect(
      credito!.vence.difference(clientes.hoy).inDays,
      inInclusiveRange(29, 30),
    );
  });

  testWidgets('Alt+7 again goes back to a normal payment', (tester) async {
    await abrir(tester);
    await alCredito(tester);
    await alCredito(tester);
    expect(find.text('Cobrar a crédito'), findsNothing);
    expect(find.text('Registrar venta'), findsOneWidget);
    await enter(tester);
    expect(cobradoNormal, isTrue);
  });
}
