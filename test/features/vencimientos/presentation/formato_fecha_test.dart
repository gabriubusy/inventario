import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/vencimientos/presentation/formato_fecha.dart';

void main() {
  test('puts the slashes in while digits are typed', () {
    expect(FormatoFecha.dar('2'), '2');
    expect(FormatoFecha.dar('28'), '28/');
    expect(FormatoFecha.dar('281'), '28/1');
    expect(FormatoFecha.dar('2811'), '28/11/');
    expect(FormatoFecha.dar('28112026'), '28/11/2026');
  });

  test('pads a single digit before a typed slash', () {
    expect(FormatoFecha.dar('5/'), '05/');
    expect(FormatoFecha.dar('5/1/2027'), '05/01/2027');
  });

  test('drops letters and what comes after the year', () {
    expect(FormatoFecha.dar('a28'), '28/');
    expect(FormatoFecha.dar('281120261'), '28/11/2026');
  });

  test('leaves deleting alone so the slash can go', () {
    const formato = FormatoFecha();
    final nuevo = formato.formatEditUpdate(
      const TextEditingValue(text: '28/'),
      const TextEditingValue(text: '28'),
    );
    expect(nuevo.text, '28');
  });
}
