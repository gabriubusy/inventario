import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/correo.dart';

void main() {
  test('accepts an address with a name, a domain and a dot', () {
    expect(correoValido('gente@dominio.com'), isTrue);
  });

  test('rejects text with no @ or no dot', () {
    expect(correoValido('dominio.com'), isFalse);
    expect(correoValido('gente@dominio'), isFalse);
    expect(correoValido(''), isFalse);
  });

  test('rejects an address with spaces', () {
    expect(correoValido('gente @dominio.com'), isFalse);
  });
}
