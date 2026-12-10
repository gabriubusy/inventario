import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/rif.dart';

void main() {
  test('accepts a RIF with dashes', () {
    expect(rifValido('J-30123456-7'), isTrue);
  });

  test('accepts it written without dashes and in lowercase', () {
    expect(rifValido('j301234567'), isTrue);
  });

  test('accepts the other kinds of RIF', () {
    for (final letra in ['V', 'E', 'P', 'G']) {
      expect(rifValido('$letra-30123456-7'), isTrue, reason: letra);
    }
  });

  test('rejects too few digits', () {
    expect(rifValido('J-3012345-6'), isFalse);
  });

  test('rejects too many digits', () {
    expect(rifValido('J-301234567-8'), isFalse);
  });

  test('rejects a letter that is not a kind of RIF', () {
    expect(rifValido('X-30123456-7'), isFalse);
  });

  test('rejects digits without their letter', () {
    expect(rifValido('301234567'), isFalse);
  });

  test('writes it with its dashes', () {
    expect(formatearRif('j301234567'), 'J-30123456-7');
  });

  test('leaves text that is not a RIF as it is', () {
    expect(formatearRif('  pendiente '), 'pendiente');
  });
}
