import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/configuracion/application/controlador_negocio.dart';
import 'package:inventario/features/configuracion/data/repositorio_negocio_en_memoria.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/recuperacion/data/enviador_correo_en_memoria.dart';
import 'package:inventario/features/recuperacion/domain/resultado_pedir_codigo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_verificar_codigo.dart';

void main() {
  late EnviadorCorreoEnMemoria enviador;
  late ControladorNegocio negocio;
  var ahora = DateTime(2026, 11, 25, 10);
  late ControladorRecuperacion controlador;

  Future<void> conCorreo(String correo) async {
    negocio = ControladorNegocio(
      RepositorioNegocioEnMemoria(DatosNegocio(correoRecuperacion: correo)),
    );
    await negocio.cargar();
    controlador = ControladorRecuperacion(
      enviador,
      negocio,
      ahora: () => ahora,
    );
  }

  setUp(() async {
    enviador = EnviadorCorreoEnMemoria();
    ahora = DateTime(2026, 11, 25, 10);
    await conCorreo('cliente@tienda.com');
  });

  group('pedirCodigo', () {
    test('refuses with no recovery email saved', () async {
      await conCorreo('');
      expect(await controlador.pedirCodigo(), isA<SinCorreoConfigurado>());
      expect(enviador.vecesEnviado, 0);
    });

    test('refuses when sending was never set up', () async {
      enviador.configurado = false;
      expect(await controlador.pedirCodigo(), isA<EnvioNoConfigurado>());
    });

    test('refuses when the SMTP server rejects it', () async {
      enviador.exito = false;
      expect(await controlador.pedirCodigo(), isA<EnvioFallido>());
    });

    test('sends a six-digit code to the saved address', () async {
      expect(await controlador.pedirCodigo(), isA<CodigoEnviado>());
      expect(enviador.ultimoDestino, 'cliente@tienda.com');
      expect(RegExp(r'^\d{6}$').hasMatch(enviador.ultimoCodigo!), isTrue);
    });

    test('a test address overrides the saved one', () async {
      await controlador.pedirCodigo(correoDePrueba: 'prueba@otra.com');
      expect(enviador.ultimoDestino, 'prueba@otra.com');
    });

    test('refuses a second one within 60 seconds', () async {
      await controlador.pedirCodigo();
      final resultado = await controlador.pedirCodigo();
      expect(resultado, isA<EsperaParaReenviar>());
      expect(enviador.vecesEnviado, 1);
    });

    test('allows a new one once 60 seconds have passed', () async {
      await controlador.pedirCodigo();
      ahora = ahora.add(const Duration(seconds: 60));
      expect(await controlador.pedirCodigo(), isA<CodigoEnviado>());
      expect(enviador.vecesEnviado, 2);
    });
  });

  group('verificarCodigo', () {
    test('refuses before any code was ever requested', () {
      expect(controlador.verificarCodigo('123456'), isA<SinCodigoPedido>());
    });

    test('accepts the code that was sent', () async {
      await controlador.pedirCodigo();
      final codigo = enviador.ultimoCodigo!;
      expect(controlador.verificarCodigo(codigo), isA<CodigoCorrecto>());
    });

    test('a verified code cannot be used again', () async {
      await controlador.pedirCodigo();
      final codigo = enviador.ultimoCodigo!;
      controlador.verificarCodigo(codigo);
      expect(controlador.verificarCodigo(codigo), isA<SinCodigoPedido>());
    });

    test('rejects a wrong code', () async {
      await controlador.pedirCodigo();
      expect(controlador.verificarCodigo('000000'), isA<CodigoIncorrecto>());
    });

    test('expires ten minutes after it was sent', () async {
      await controlador.pedirCodigo();
      final codigo = enviador.ultimoCodigo!;
      ahora = ahora.add(const Duration(minutes: 10, seconds: 1));
      expect(controlador.verificarCodigo(codigo), isA<CodigoExpirado>());
    });

    test('the first two wrong codes cost no wait', () async {
      await controlador.pedirCodigo();
      controlador.verificarCodigo('000000');
      controlador.verificarCodigo('000000');
      expect(controlador.esperaRestante, Duration.zero);
    });

    test('the third wrong code waits, and the wait grows', () async {
      await controlador.pedirCodigo();
      controlador.verificarCodigo('000000');
      controlador.verificarCodigo('000000');
      expect(controlador.verificarCodigo('000000'), isA<DemasiadosIntentos>());
      expect(controlador.esperaRestante, const Duration(seconds: 5));
    });

    test('a fifth wrong code throws the code away', () async {
      await controlador.pedirCodigo();
      controlador.verificarCodigo('000000'); // 1: free
      controlador.verificarCodigo('000000'); // 2: free
      ahora = ahora.add(const Duration(seconds: 5));
      controlador.verificarCodigo('000000'); // 3: waits 5 s
      ahora = ahora.add(const Duration(seconds: 15));
      controlador.verificarCodigo('000000'); // 4: waits 15 s
      ahora = ahora.add(const Duration(seconds: 30));
      final resultado = controlador.verificarCodigo('000000'); // 5: discarded
      expect(resultado, isA<DemasiadosIntentos>());
      expect((resultado as DemasiadosIntentos).esperaHasta, isNull);
      expect(controlador.esperaRestante, Duration.zero);
      // A new one can be asked for right away, the old one being gone.
      expect(await controlador.pedirCodigo(), isA<CodigoEnviado>());
    });
  });
}
