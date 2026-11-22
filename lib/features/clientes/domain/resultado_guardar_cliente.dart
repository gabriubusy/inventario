import 'package:inventario/features/clientes/domain/cliente.dart';

sealed class ResultadoGuardarCliente {
  const ResultadoGuardarCliente();
}

class ClienteGuardado extends ResultadoGuardarCliente {
  const ClienteGuardado(this.cliente);

  final Cliente cliente;
}

/// Another customer already uses that name (ignoring case and accents).
class NombreClienteRepetido extends ResultadoGuardarCliente {
  const NombreClienteRepetido();
}
