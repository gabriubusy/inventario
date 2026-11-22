import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';

/// How much was paid one way, in that way's own currency.
class PagoRecibo {
  const PagoRecibo({
    required this.medio,
    required this.monto,
    this.referencia = '',
  });

  final MedioPago medio;
  final int monto;
  final String referencia;

  String get textoMonto => switch (medio.moneda) {
    Moneda.dolares => formatearDolares(monto),
    Moneda.bolivares => formatearBolivares(monto),
  };

  @override
  bool operator ==(Object other) =>
      other is PagoRecibo &&
      other.medio == medio &&
      other.monto == monto &&
      other.referencia == referencia;

  @override
  int get hashCode => Object.hash(medio, monto, referencia);
}
