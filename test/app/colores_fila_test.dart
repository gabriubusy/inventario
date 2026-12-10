import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/colores_fila.dart';
import 'package:inventario/app/tema.dart';

void main() {
  late ColorScheme colores;
  late ColoresFila elegida;
  late ColoresFila suelta;

  Future<void> mirar(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Builder(
          builder: (context) {
            colores = Theme.of(context).colorScheme;
            elegida = ColoresFila.de(context, elegida: true);
            suelta = ColoresFila.de(context, elegida: false);
            return const SizedBox();
          },
        ),
      ),
    );
  }

  testWidgets('the chosen row is filled with the accent colour', (
    tester,
  ) async {
    await mirar(tester);
    expect(elegida.fondo, colores.primary);
    expect(elegida.decoracion().color, colores.primary);
  });

  testWidgets('its text turns white', (tester) async {
    await mirar(tester);
    expect(elegida.texto, colores.onPrimary);
    expect(elegida.suave.a, lessThan(1));
    expect(elegida.suave.withValues(alpha: 1), colores.onPrimary);
  });

  testWidgets('a row that is not chosen keeps the card behind it', (
    tester,
  ) async {
    await mirar(tester);
    expect(suelta.fondo, isNull);
    expect(suelta.texto, colores.onSurface);
  });
}
