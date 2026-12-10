import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/recuperacion/data/enviador_correo_mailer.dart';
import 'package:inventario/features/recuperacion/domain/resultado_envio.dart';
import 'package:mailer/mailer.dart';

void main() {
  test('without a user and a password it is not set up', () {
    const enviador = EnviadorCorreoMailer(usuario: '', clave: '');
    expect(enviador.configurado, isFalse);
  });

  test('and it says so instead of reaching the network', () async {
    const enviador = EnviadorCorreoMailer(usuario: '', clave: '');
    final resultado = await enviador.enviar(
      destino: 'alguien@ejemplo.com',
      codigo: '123456',
    );
    expect(resultado, isA<CorreoNoEnviado>());
  });

  test('an app password pasted with its spaces still counts', () {
    const enviador = EnviadorCorreoMailer(
      usuario: ' tienda@gmail.com ',
      clave: 'abcd efgh ijkl mnop',
    );
    expect(enviador.configurado, isTrue);
  });

  test('spaces alone are no password', () {
    const enviador = EnviadorCorreoMailer(
      usuario: 'tienda@gmail.com',
      clave: '   ',
    );
    expect(enviador.configurado, isFalse);
  });

  test('the reason carries what the server listed', () {
    final problema = SmtpMessageValidationException('Sin destinatario', [
      Problem('500', 'No recipients'),
    ]);
    expect(motivoDeMailer(problema), 'Sin destinatario · 500 No recipients');
  });

  test('a reason with nothing listed is the message alone', () {
    expect(
      motivoDeMailer(SmtpNoGreetingException('El servidor no saludó')),
      'El servidor no saludó',
    );
  });
}
