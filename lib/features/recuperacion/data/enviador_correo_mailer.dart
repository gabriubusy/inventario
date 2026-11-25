import 'dart:io';

import 'package:inventario/features/recuperacion/domain/enviador_correo.dart';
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

  @override
  bool get configurado => _usuario.isNotEmpty && _clave.isNotEmpty;

  @override
  Future<bool> enviar({required String destino, required String codigo}) async {
    if (!configurado) return false;
    final mensaje = Message()
      ..from = Address(_usuario, 'Inventario')
      ..recipients.add(destino)
      ..subject = 'Código de recuperación · Inventario'
      ..text =
          'Tu código de recuperación es $codigo.\n\n'
          'Vale por 10 minutos. Si no lo pediste, ignora este correo.';
    try {
      await send(mensaje, gmail(_usuario, _clave));
      return true;
    } on MailerException {
      return false;
    } on SocketException {
      return false;
    }
  }
}
