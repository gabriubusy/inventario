import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';

/// The figures on top of the customers screen.
class ResumenPorCobrar {
  const ResumenPorCobrar({
    required this.debe,
    required this.vencido,
    required this.vencidas,
    required this.clientesConDeuda,
  });

  factory ResumenPorCobrar.de(Iterable<CuentaPorCobrar> cuentas, DateTime hoy) {
    var debe = 0;
    var vencido = 0;
    var vencidas = 0;
    final deudores = <String>{};
    for (final cuenta in cuentas) {
      if (cuenta.debe <= 0) continue;
      debe += cuenta.debe;
      deudores.add(cuenta.venta.clienteId ?? '');
      if (cuenta.estado(hoy) == EstadoCobro.vencida) {
        vencido += cuenta.debe;
        vencidas++;
      }
    }
    return ResumenPorCobrar(
      debe: debe,
      vencido: vencido,
      vencidas: vencidas,
      clientesConDeuda: deudores.length,
    );
  }

  /// Dollar hundredths.
  final int debe;
  final int vencido;
  final int vencidas;
  final int clientesConDeuda;

  @override
  bool operator ==(Object other) =>
      other is ResumenPorCobrar &&
      other.debe == debe &&
      other.vencido == vencido &&
      other.vencidas == vencidas &&
      other.clientesConDeuda == clientesConDeuda;

  @override
  int get hashCode => Object.hash(debe, vencido, vencidas, clientesConDeuda);
}
