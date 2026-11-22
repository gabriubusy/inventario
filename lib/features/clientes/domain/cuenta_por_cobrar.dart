import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

/// Where a credit sale stands.
enum EstadoCobro {
  pagada('Pagada'),
  vencida('Vencida'),
  porVencer('Vence pronto'),
  alDia('Al día');

  const EstadoCobro(this.etiqueta);

  final String etiqueta;
}

/// A credit sale with what the customer paid since and what came off it
/// when goods were cancelled or returned.
class CuentaPorCobrar {
  const CuentaPorCobrar({
    required this.venta,
    required this.abonos,
    this.reducido = 0,
  });

  /// Days ahead in which a sale counts as "vence pronto".
  static const diasAviso = 7;

  final Venta venta;
  final List<AbonoCliente> abonos;

  /// Dollar hundredths taken off by cancelled or returned lines.
  final int reducido;

  /// In dollar hundredths.
  int get abonado => abonos.fold(0, (suma, a) => suma + a.monto);

  /// What the customer still owes, in dollar hundredths.
  int get debe {
    final queda = venta.credito - abonado - reducido;
    return queda < 0 ? 0 : queda;
  }

  /// Negative once it is overdue.
  int diasParaVencer(DateTime hoy) => diasEntre(hoy, venta.vence ?? hoy);

  EstadoCobro estado(DateTime hoy) {
    if (debe <= 0) return EstadoCobro.pagada;
    final dias = diasParaVencer(hoy);
    if (dias < 0) return EstadoCobro.vencida;
    if (dias <= diasAviso) return EstadoCobro.porVencer;
    return EstadoCobro.alDia;
  }
}
