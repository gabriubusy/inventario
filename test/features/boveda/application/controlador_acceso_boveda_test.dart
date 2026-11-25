import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/boveda/application/controlador_acceso_boveda.dart';
import 'package:inventario/features/boveda/application/estado_acceso_boveda.dart';
import 'package:inventario/features/boveda/data/almacen_clave_boveda_en_memoria.dart';
import 'package:inventario/features/boveda/domain/clave_boveda.dart';

void main() {
  var ahora = DateTime(2026, 11, 20, 8);
  late AlmacenClaveBovedaEnMemoria almacen;
  late ControladorAccesoBoveda acceso;

  ClaveBoveda clave(String digitos) => ClaveBoveda.tryParse(digitos)!;

  setUp(() async {
    ahora = DateTime(2026, 11, 20, 8);
    almacen = AlmacenClaveBovedaEnMemoria();
    acceso = ControladorAccesoBoveda(almacen, ahora: () => ahora);
    await acceso.cargar();
  });

  tearDown(() => acceso.dispose());

  test('the first visit has no password yet', () {
    expect(acceso.estado, isA<BovedaSinClave>());
  });

  test(
    'setting the password goes in, and it is kept only as a print',
    () async {
      await acceso.crearClave(clave('123456'));
      expect(acceso.estado, isA<BovedaDesbloqueada>());
      expect(await almacen.leerHuella(), isNot(contains('123456')));
    },
  );

  test('later visits ask for it, and the right one opens', () async {
    await acceso.crearClave(clave('123456'));
    acceso.bloquear();
    expect(acceso.estado, isA<BovedaBloqueada>());
    await acceso.entrar(clave('123456'));
    expect(acceso.estado, isA<BovedaDesbloqueada>());
  });

  test('a wrong one stays locked and says so', () async {
    await acceso.crearClave(clave('123456'));
    acceso.bloquear();
    await acceso.entrar(clave('000000'));
    final estado = acceso.estado as BovedaBloqueada;
    expect(estado.incorrecta, isTrue);
  });

  test('from the third wrong one it makes you wait', () async {
    await acceso.crearClave(clave('123456'));
    acceso.bloquear();
    await acceso.entrar(clave('000000'));
    await acceso.entrar(clave('000000'));
    expect(acceso.esperaRestante, Duration.zero);
    await acceso.entrar(clave('000000'));
    expect(acceso.esperaRestante, const Duration(seconds: 5));
    // Even the right password waits.
    await acceso.entrar(clave('123456'));
    expect(acceso.estado, isA<BovedaBloqueada>());
    ahora = ahora.add(const Duration(seconds: 6));
    await acceso.entrar(clave('123456'));
    expect(acceso.estado, isA<BovedaDesbloqueada>());
  });

  test('an existing password is never replaced by setting another', () async {
    await acceso.crearClave(clave('123456'));
    acceso.bloquear();
    await acceso.crearClave(clave('654321'));
    expect(acceso.estado, isA<BovedaBloqueada>());
    await acceso.entrar(clave('123456'));
    expect(acceso.estado, isA<BovedaDesbloqueada>());
  });

  test(
    'recovering by email overwrites the password and unlocks at once',
    () async {
      await acceso.crearClave(clave('123456'));
      acceso.bloquear();
      await acceso.fijarClaveSinActual(clave('654321'));
      expect(acceso.estado, isA<BovedaDesbloqueada>());
      acceso.bloquear();
      await acceso.entrar(clave('123456'));
      expect(acceso.estado, isA<BovedaBloqueada>());
      acceso.bloquear();
      await acceso.entrar(clave('654321'));
      expect(acceso.estado, isA<BovedaDesbloqueada>());
    },
  );
}
