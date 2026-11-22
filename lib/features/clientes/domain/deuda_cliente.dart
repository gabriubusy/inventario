import 'package:inventario/core/texto.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';

/// What one customer owes across all their credit sales.
class DeudaCliente {
  const DeudaCliente({
    required this.cliente,
    required this.debe,
    required this.estado,
    required this.dias,
    required this.facturas,
  });

  /// Groups [cuentas] by customer and orders them for the list: overdue
  /// first, then due soon, then on time, the biggest debt first within each;
  /// customers owing nothing close the list by name.
  static List<DeudaCliente> de(
    List<Cliente> clientes,
    List<CuentaPorCobrar> cuentas,
    DateTime hoy,
  ) {
    final lista = [
      for (final cliente in clientes)
        DeudaCliente._de(cliente, [
          for (final c in cuentas)
            if (c.venta.clienteId == cliente.id && c.debe > 0) c,
        ], hoy),
    ];
    return lista..sort(_comparar);
  }

  factory DeudaCliente._de(
    Cliente cliente,
    List<CuentaPorCobrar> pendientes,
    DateTime hoy,
  ) {
    if (pendientes.isEmpty) {
      return DeudaCliente(
        cliente: cliente,
        debe: 0,
        estado: EstadoCobro.pagada,
        dias: 0,
        facturas: 0,
      );
    }
    // The sale closest to (or furthest past) its due date sets the status.
    final urgente =
        ([...pendientes]..sort(
              (a, b) => a.diasParaVencer(hoy).compareTo(b.diasParaVencer(hoy)),
            ))
            .first;
    return DeudaCliente(
      cliente: cliente,
      debe: pendientes.fold(0, (suma, c) => suma + c.debe),
      estado: urgente.estado(hoy),
      dias: urgente.diasParaVencer(hoy),
      facturas: pendientes.length,
    );
  }

  static int _comparar(DeudaCliente a, DeudaCliente b) {
    final conDeuda = (b.debe > 0 ? 1 : 0) - (a.debe > 0 ? 1 : 0);
    if (conDeuda != 0) return conDeuda;
    if (a.debe > 0) {
      final porEstado = a.estado.index.compareTo(b.estado.index);
      // pagada < vencida < porVencer < alDia, and pagada never owes.
      if (porEstado != 0) return porEstado;
      return b.debe.compareTo(a.debe);
    }
    return normalizarParaBusqueda(a.cliente.nombre)
        .compareTo(normalizarParaBusqueda(b.cliente.nombre));
  }

  final Cliente cliente;

  /// Dollar hundredths.
  final int debe;
  final EstadoCobro estado;

  /// Days to the most urgent due date; negative when it is past.
  final int dias;

  /// Credit sales still owing.
  final int facturas;

  bool get debeAlgo => debe > 0;
}
