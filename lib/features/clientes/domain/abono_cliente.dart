import 'package:inventario/core/medio_pago.dart';

/// A payment by a customer towards one of their credit sales.
class AbonoCliente {
  const AbonoCliente({
    this.id = '',
    required this.clienteId,
    required this.ventaId,
    required this.fecha,
    required this.medio,
    required this.monto,
    required this.entregado,
    this.tasa,
    this.referencia = '',
    this.nota = '',
  });

  /// Empty until the repository stores it.
  final String id;
  final String clienteId;
  final String ventaId;
  final DateTime fecha;
  final MedioPago medio;

  /// What it takes off the debt, in dollar hundredths.
  final int monto;

  /// What was handed over, in hundredths of the medio's currency.
  final int entregado;

  /// Bs per dollar (hundredths) used to convert a payment in bolívares.
  final int? tasa;

  /// Transfer or mobile-payment number; empty when there is none.
  final String referencia;
  final String nota;

  AbonoCliente conId(String id) => AbonoCliente(
    id: id,
    clienteId: clienteId,
    ventaId: ventaId,
    fecha: fecha,
    medio: medio,
    monto: monto,
    entregado: entregado,
    tasa: tasa,
    referencia: referencia,
    nota: nota,
  );

  @override
  bool operator ==(Object other) =>
      other is AbonoCliente &&
      other.id == id &&
      other.clienteId == clienteId &&
      other.ventaId == ventaId &&
      other.fecha == fecha &&
      other.medio == medio &&
      other.monto == monto &&
      other.entregado == entregado &&
      other.tasa == tasa &&
      other.referencia == referencia &&
      other.nota == nota;

  @override
  int get hashCode => Object.hash(
    id,
    clienteId,
    ventaId,
    fecha,
    medio,
    monto,
    entregado,
    tasa,
    referencia,
    nota,
  );
}
