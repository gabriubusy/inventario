// Checks the Gmail account used for the recovery codes, printing whatever
// the server answers. Nothing here is saved: the password is an argument.
//
//   dart run tool/probar_smtp.dart <usuario@gmail.com> <clave> [destino]
import 'dart:io';

import 'package:inventario/features/recuperacion/data/enviador_correo_mailer.dart';
import 'package:inventario/features/recuperacion/domain/resultado_envio.dart';

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stdout.writeln(
      'Uso: dart run tool/probar_smtp.dart <usuario@gmail.com> '
      '<clave de aplicación> [destino]',
    );
    exitCode = 64;
    return;
  }
  final [usuario, clave, ...resto] = args;
  final destino = resto.isEmpty ? usuario : resto.first;
  stdout.writeln('Enviando de $usuario a $destino…');
  final enviador = EnviadorCorreoMailer(usuario: usuario, clave: clave);
  final resultado = await enviador.enviar(destino: destino, codigo: '123456');
  switch (resultado) {
    case CorreoEnviado():
      stdout.writeln('Enviado. Revisa la bandeja de $destino.');
    case CorreoNoEnviado(:final motivo):
      stdout.writeln('No se envió: $motivo');
      exitCode = 1;
  }
}
