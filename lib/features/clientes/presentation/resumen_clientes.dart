import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/clientes/domain/resumen_por_cobrar.dart';
import 'package:inventario/features/inicio/presentation/cifra_del_dia.dart';

/// The three figures on top: what is owed, what is overdue and who owes.
class ResumenClientes extends StatelessWidget {
  const ResumenClientes({
    super.key,
    required this.resumen,
    required this.clientes,
    this.aBolivares,
  });

  final ResumenPorCobrar resumen;

  /// Customers in all, to say "3 de 11 clientes".
  final int clientes;
  final int? Function(int)? aBolivares;

  @override
  Widget build(BuildContext context) {
    final enBs = aBolivares?.call(resumen.debe);
    String facturas(int n) =>
        n == 1 ? '1 factura pasada de fecha' : '$n facturas pasadas de fecha';
    return Row(
      spacing: context.espaciado.md,
      children: [
        Expanded(
          child: CifraDelDia(
            titulo: 'Nos deben en total',
            valor: formatearDolares(resumen.debe),
            detalle: enBs == null
                ? 'Sin tasa de hoy'
                : '${formatearBolivares(enBs)} a la tasa de hoy',
          ),
        ),
        Expanded(
          child: CifraDelDia(
            titulo: 'Vencido',
            valor: formatearDolares(resumen.vencido),
            detalle: facturas(resumen.vencidas),
            color: resumen.vencidas > 0
                ? context.coloresEstado.textoAgotado
                : null,
          ),
        ),
        Expanded(
          child: CifraDelDia(
            titulo: 'Clientes con deuda',
            valor: '${resumen.clientesConDeuda}',
            detalle: 'de $clientes clientes',
          ),
        ),
      ],
    );
  }
}
