import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/logo_inventario.dart';

void main() {
  testWidgets('the shield renders with its proportion and no errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: LogoInventario(tamano: 200))),
    );
    await tester.pump();

    final caja = tester.getSize(find.byType(Image));
    expect(caja.height, 200);
    expect(caja.width / caja.height, closeTo(352 / 421, 0.001));
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel("Carnicería Cheche's"), findsOneWidget);
  });
}
