import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/montos_por_medio.dart';
import 'package:inventario/features/boveda/domain/clave_boveda.dart';

void main() {
  test('only six digits make a vault password', () {
    expect(ClaveBoveda.tryParse('123456'), isNotNull);
    expect(ClaveBoveda.tryParse('1234'), isNull);
    expect(ClaveBoveda.tryParse('1234567'), isNull);
    expect(ClaveBoveda.tryParse('12345a'), isNull);
  });

  test('the password never shows its digits when printed', () {
    expect('${ClaveBoveda.tryParse('123456')}', isNot(contains('123')));
  });

  test('amounts by way of paying survive being kept as text', () {
    const montos = {
      MedioPago.efectivoDolares: 2000,
      MedioPago.pagoMovil: -443115,
    };
    expect(montosDeTexto(textoDeMontos(montos)), montos);
  });

  test('damaged amount text is skipped instead of failing', () {
    expect(montosDeTexto('zelle=10;nada;efectivoDolares=x;viejo=5'), {
      MedioPago.zelle: 10,
    });
    expect(montosDeTexto(''), isEmpty);
  });
}
