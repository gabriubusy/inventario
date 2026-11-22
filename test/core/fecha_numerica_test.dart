import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/fecha_numerica.dart';

void main() {
  test('writes a date as dd/mm/aaaa with zeros', () {
    expect(formatearFechaNumerica(DateTime(2026, 1, 5)), '05/01/2026');
  });

  test('reads dd/mm/aaaa and other separators', () {
    expect(leerFechaNumerica('28/11/2026'), DateTime(2026, 11, 28));
    expect(leerFechaNumerica('5-1-2027'), DateTime(2027, 1, 5));
    expect(leerFechaNumerica(' 05.01.2027 '), DateTime(2027, 1, 5));
  });

  test('rejects days that do not exist and half-written dates', () {
    expect(leerFechaNumerica('31/02/2026'), isNull);
    expect(leerFechaNumerica('28/13/2026'), isNull);
    expect(leerFechaNumerica('28/11'), isNull);
    expect(leerFechaNumerica(''), isNull);
  });

  test('accepts 29 February only in leap years', () {
    expect(leerFechaNumerica('29/02/2028'), DateTime(2028, 2, 29));
    expect(leerFechaNumerica('29/02/2027'), isNull);
  });
}
