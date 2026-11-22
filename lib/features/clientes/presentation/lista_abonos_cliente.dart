import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';

/// What a customer paid so far, newest first: "12 nov · Pago móvil · a V-004".
class ListaAbonosCliente extends StatelessWidget {
  const ListaAbonosCliente({
    super.key,
    required this.abonos,
    required this.hoy,
    required this.numeroDe,
  });

  final List<AbonoCliente> abonos;
  final DateTime hoy;

  /// "V-004" of the sale an payment went to; empty when it is unknown.
  final String Function(AbonoCliente) numeroDe;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    const cifras = [FontFeature.tabularFigures()];
    if (abonos.isEmpty) {
      return Text(
        'Todavía no ha abonado',
        style: tema.textTheme.bodyMedium?.copyWith(
          color: colores.onSurfaceVariant,
        ),
      );
    }
    return Column(
      spacing: espaciado.sm,
      children: [
        for (final abono in abonos)
          Row(
            spacing: espaciado.md,
            children: [
              Expanded(
                child: Text(
                  [
                    formatearFechaCorta(abono.fecha, hoy),
                    abono.medio.etiqueta,
                    'a ${numeroDe(abono)}',
                    if (abono.medio.moneda == Moneda.bolivares)
                      formatearBolivares(abono.entregado),
                  ].join(' · '),
                  style: tema.textTheme.bodyMedium,
                ),
              ),
              Text(
                '+${formatearDolares(abono.monto)}',
                style: tema.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: cifras,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
