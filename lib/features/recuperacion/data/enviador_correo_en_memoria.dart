import 'package:inventario/features/recuperacion/domain/enviador_correo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_envio.dart';

/// For tests: records what would have been sent, sends nothing for real.
class EnviadorCorreoEnMemoria implements EnviadorCorreo {
  EnviadorCorreoEnMemoria({this.configurado = true, this.exito = true});

  @override
  bool configurado;

  /// Whether [enviar] should report success.
  bool exito;

  /// What a failure blames; the screens show it as it is.
  String motivo = 'el servidor de prueba dijo que no';

  String? ultimoDestino;
  String? ultimoCodigo;
  int vecesEnviado = 0;

  @override
  Future<ResultadoEnvio> enviar({
    required String destino,
    required String codigo,
  }) async {
    ultimoDestino = destino;
    ultimoCodigo = codigo;
    vecesEnviado++;
    return exito ? const CorreoEnviado() : CorreoNoEnviado(motivo);
  }
}
