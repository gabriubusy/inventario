import 'dart:io';

import 'package:inventario/features/recuperacion/domain/enviador_correo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_envio.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

/// Sends the recovery code over Gmail's SMTP. The account comes only from
/// `--dart-define`, never written to a file in the repo.
class EnviadorCorreoMailer implements EnviadorCorreo {
  const EnviadorCorreoMailer({
    this._usuario = _usuarioDefinido,
    this._clave = _claveDefinida,
  });

  static const _usuarioDefinido = String.fromEnvironment('SMTP_USUARIO');
  static const _claveDefinida = String.fromEnvironment('SMTP_CLAVE');

  final String _usuario;
  final String _clave;

  String get _cuenta => _usuario.trim();

  /// Google shows the app password as "abcd efgh ijkl mnop"; pasted with its
  /// spaces, SMTP answers 535, so they come off here.
  String get _contrasena => _clave.replaceAll(RegExp(r'\s'), '');

  @override
  bool get configurado => _cuenta.isNotEmpty && _contrasena.isNotEmpty;

  @override
  Future<ResultadoEnvio> enviar({
    required String destino,
    required String codigo,
  }) async {
    if (!configurado) {
      return const CorreoNoEnviado('falta el usuario o la contraseña SMTP');
    }
    final mensaje = Message()
      ..from = Address(_cuenta, 'Inventario')
      ..recipients.add(destino)
      ..subject = 'Código de recuperación · Inventario'
      ..text =
          'Tu código de recuperación es $codigo.\n\n'
          'Vale por 10 minutos. Si no lo pediste, ignora este correo.';
    try {
      await send(mensaje, gmail(_cuenta, _contrasena));
      return const CorreoEnviado();
    } on SmtpClientAuthenticationException catch (e) {
      // Gmail only takes an app password, and only with 2-step on.
      return CorreoNoEnviado(
        'Gmail no aceptó la cuenta $_cuenta ni su contraseña de aplicación, '
        'que tiene ${_contrasena.length} letras y debería tener 16 '
        '(${e.message})',
      );
    } on MailerException catch (e) {
      return CorreoNoEnviado(motivoDeMailer(e));
    } on SocketException catch (e) {
      return CorreoNoEnviado('sin conexión con el servidor (${e.message})');
    }
  }
}

/// What the server said, with each problem it listed; the screens show it
/// as it is, because "no pudo enviar" leaves nowhere to look.
String motivoDeMailer(MailerException e) {
  final detalles = e.problems.map((p) => '${p.code} ${p.msg}').join(' · ');
  return detalles.isEmpty ? e.message : '${e.message} · $detalles';
}
