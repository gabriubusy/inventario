import 'package:inventario/core/listas.dart';
import 'package:inventario/features/productos/domain/lista_precio.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';

/// A ticket: what it came to and how it was paid. Its products are the
/// sale movements that carry its id. A credit sale is paid only in part:
/// the rest is [credito], owed by a customer.
class Venta {
  const Venta({
    this.id = '',
    required this.fecha,
    required this.total,
    this.tasa,
    required this.pagos,
    this.lista = ListaPrecio.detal,
    this.clienteId,
    this.vence,
    this.credito = 0,
  });

  /// Empty until the repository stores it.
  final String id;
  final DateTime fecha;

  /// Dollar hundredths.
  final int total;

  /// Bs per dollar (hundredths) it was charged at; null without a rate.
  final int? tasa;
  final List<PagoVenta> pagos;

  /// The price list its lines were priced at.
  final ListaPrecio lista;

  /// The customer who owes [credito]; null for a sale paid in full.
  final String? clienteId;

  /// When the credit falls due; null without credit.
  final DateTime? vence;

  /// Dollar hundredths left unpaid when the ticket was closed.
  final int credito;

  bool get esACredito => clienteId != null && credito > 0;

  Venta conId(String id) => Venta(
    id: id,
    fecha: fecha,
    total: total,
    tasa: tasa,
    pagos: pagos,
    lista: lista,
    clienteId: clienteId,
    vence: vence,
    credito: credito,
  );

  @override
  bool operator ==(Object other) =>
      other is Venta &&
      other.id == id &&
      other.fecha == fecha &&
      other.total == total &&
      other.tasa == tasa &&
      other.lista == lista &&
      other.clienteId == clienteId &&
      other.vence == vence &&
      other.credito == credito &&
      listasIguales(other.pagos, pagos);

  @override
  int get hashCode => Object.hash(
    id,
    fecha,
    total,
    tasa,
    lista,
    clienteId,
    vence,
    credito,
    Object.hashAll(pagos),
  );
}
