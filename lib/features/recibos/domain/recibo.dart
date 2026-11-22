import 'package:inventario/core/listas.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/productos/domain/lista_precio.dart';
import 'package:inventario/features/recibos/domain/linea_recibo.dart';
import 'package:inventario/features/recibos/domain/pago_recibo.dart';

/// Everything printed on a sale's receipt, ready to lay out.
class Recibo {
  const Recibo({
    required this.negocio,
    required this.numero,
    required this.fecha,
    required this.lineas,
    required this.total,
    this.totalBolivares,
    this.tasa,
    required this.pagos,
    this.vuelto = 0,
    this.vueltoBolivares = 0,
    this.lista = ListaPrecio.detal,
    this.credito = 0,
    this.cliente = '',
  });

  final DatosNegocio negocio;

  /// "V-004": the day's correlative.
  final String numero;
  final DateTime fecha;
  final List<LineaRecibo> lineas;

  /// Dollar hundredths.
  final int total;

  /// Bs hundredths at the sale's rate; null when the sale had none.
  final int? totalBolivares;

  /// Bs per dollar (hundredths) the sale was charged at.
  final int? tasa;
  final List<PagoRecibo> pagos;

  /// Change handed back, in dollar and Bs hundredths; 0 when none.
  final int vuelto;
  final int vueltoBolivares;

  /// Only worth printing when it is not Detal.
  final ListaPrecio lista;

  /// Dollar hundredths still owed by [cliente] when sold on credit; 0 when
  /// paid in full.
  final int credito;
  final String cliente;

  bool get tieneVuelto => vuelto > 0;

  bool get esACredito => credito > 0;

  @override
  bool operator ==(Object other) =>
      other is Recibo &&
      other.negocio == negocio &&
      other.numero == numero &&
      other.fecha == fecha &&
      other.total == total &&
      other.totalBolivares == totalBolivares &&
      other.tasa == tasa &&
      other.vuelto == vuelto &&
      other.vueltoBolivares == vueltoBolivares &&
      other.lista == lista &&
      other.credito == credito &&
      other.cliente == cliente &&
      listasIguales(other.lineas, lineas) &&
      listasIguales(other.pagos, pagos);

  @override
  int get hashCode => Object.hash(
    negocio,
    numero,
    fecha,
    total,
    totalBolivares,
    tasa,
    vuelto,
    vueltoBolivares,
    lista,
    credito,
    cliente,
    Object.hashAll(lineas),
    Object.hashAll(pagos),
  );
}
