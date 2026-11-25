import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/recuperacion/domain/generador_codigo.dart';

void main() {
  test('is always six digits', () {
    final codigo = GeneradorCodigo.nuevo(azar: Random(1));
    expect(codigo.length, 6);
    expect(RegExp(r'^\d{6}$').hasMatch(codigo), isTrue);
  });

  test('two codes from the same seeded source can differ in order', () {
    final primero = GeneradorCodigo.nuevo(azar: Random(1));
    final segundo = GeneradorCodigo.nuevo(azar: Random(2));
    expect(primero == segundo, isFalse);
  });
}
