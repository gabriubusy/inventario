/// Who a ticket's unpaid part is charged to and until when.
class CreditoVenta {
  const CreditoVenta({required this.clienteId, required this.vence});

  final String clienteId;
  final DateTime vence;

  @override
  bool operator ==(Object other) =>
      other is CreditoVenta &&
      other.clienteId == clienteId &&
      other.vence == vence;

  @override
  int get hashCode => Object.hash(clienteId, vence);
}
