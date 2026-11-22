import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recibos/data/almacen_formato_recibo_en_memoria.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/presentation/seccion_recibo.dart';
import 'package:inventario/features/salidas/domain/resultado_cobro.dart';
import 'package:inventario/features/salidas/presentation/aviso_venta.dart';
import 'package:inventario/features/salidas/presentation/dialogo_ventas_hoy.dart';

import '../escenario_recibos.dart';

void main() {
  late EscenarioRecibos escenario;
  late ImpresorFalso impresor;
  late ControladorRecibos recibos;

  setUp(() async {
    escenario = await EscenarioRecibos.crear();
    impresor = ImpresorFalso();
    recibos = ControladorRecibos(
      impresor: impresor,
      almacen: AlmacenFormatoReciboEnMemoria(),
      salidas: escenario.salidas,
      movimientos: escenario.movimientos,
    );
  });

  tearDown(() {
    recibos.dispose();
    escenario.cerrar();
  });

  testWidgets('the sale notice offers the receipt and prints it', (
    tester,
  ) async {
    final resultado = await escenario.cobrar() as VentaCobrada;
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => mostrarVentaCobrada(
                ScaffoldMessenger.of(context),
                escenario.salidas,
                resultado.venta,
                recibos: recibos,
              ),
              child: const Text('cobrar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('cobrar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Imprimir recibo'), findsOneWidget);
    expect(find.text('Alt+I'), findsOneWidget);
    expect(find.textContaining('Deshacer'), findsOneWidget);

    await tester.tap(find.text('Imprimir recibo'));
    await tester.pump();
    await tester.pump();
    expect(impresor.impresos, hasLength(1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Recibo guardado o impreso'), findsOneWidget);
  });

  testWidgets('Alt+I in Ventas reprints the chosen ticket', (tester) async {
    await escenario.cobrar();
    await tester.binding.setSurfaceSize(const Size(1280, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: DialogoVentasHoy(
            movimientos: escenario.movimientos,
            salidas: escenario.salidas,
            existencias: escenario.existencias,
            recibos: recibos,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    await tester.pump();
    expect(impresor.impresos.single.$1.lineas.single.producto, 'Carne molida');
    expect(find.text('Recibo guardado o impreso'), findsOneWidget);
  });

  testWidgets('the paper picker changes and remembers the format', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(body: SeccionRecibo(recibos: recibos)),
      ),
    );
    await tester.tap(find.text('A5 en PDF'));
    await tester.pump();
    expect(recibos.formato, FormatoRecibo.a5);
  });
}
