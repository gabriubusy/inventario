import 'package:inventario/features/recuperacion/domain/enviador_correo.dart';

/// For tests: records what would have been sent, sends nothing for real.
class EnviadorCorreoEnMemoria implements EnviadorCorreo {
  EnviadorCorreoEnMemoria({this.configurado = true, this.exito = true});

  @override
  bool configurado;

  /// Whether [enviar] should report success.
  bool exito;

  String? ultimoDestino;
  String? ultimoCodigo;
  int vecesEnviado = 0;

  @override
  Future<bool> enviar({required String destino, required String codigo}) async {
    ultimoDestino = destino;
    ultimoCodigo = codigo;
    vecesEnviado++;
    return exito;
  }
}
