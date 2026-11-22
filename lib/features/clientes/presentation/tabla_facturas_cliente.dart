import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/clientes/presentation/chip_estado_cobro.dart';

/// The credit sales of one customer, oldest first, with what each owes.
class TablaFacturasCliente extends StatelessWidget {
  const TablaFacturasCliente({
    super.key,
    required this.cuentas,
    required this.hoy,
    required this.numeroDe,
  });

  static const _flex = [3, 3, 4, 3, 3, 3];

  final List<CuentaPorCobrar> cuentas;
  final DateTime hoy;

  /// "V-004" for a sale, as its receipt says.
  final String Function(CuentaPorCobrar) numeroDe;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    const cifras = [FontFeature.tabularFigures()];
    final base = tema.textTheme.bodyMedium?.copyWith(fontFeatures: cifras);
    final suave = base?.copyWith(color: colores.onSurfaceVariant);
    Widget fila(List<Widget> celdas) => Row(
      spacing: espaciado.md,
      children: [
        for (final (i, celda) in celdas.indexed)
          Expanded(flex: _flex[i], child: celda),
      ],
    );
    Text derecha(String texto, TextStyle? estilo) =>
        Text(texto, textAlign: TextAlign.right, style: estilo);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colores.outlineVariant),
        borderRadius: BorderRadius.circular(espaciado.md),
      ),
      child: Column(
        children: [
          ColoredBox(
            color: colores.surfaceContainerLowest,
            child: Padding(
              padding: EdgeInsets.all(espaciado.md),
              child: fila([
                for (final (t, alDerecha) in const [
                  ('FACTURA', false),
                  ('FECHA', false),
                  ('VENCE', false),
                  ('TOTAL', true),
                  ('ABONADO', true),
                  ('DEBE', true),
                ])
                  Text(
                    t,
                    textAlign: alDerecha ? TextAlign.right : TextAlign.left,
                    style: tema.textTheme.labelSmall?.copyWith(
                      color: colores.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ]),
            ),
          ),
          for (final cuenta in cuentas)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colores.outlineVariant)),
              ),
              child: Padding(
                padding: EdgeInsets.all(espaciado.md),
                child: fila([
                  Text(
                    numeroDe(cuenta),
                    style: base?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    formatearFechaCorta(cuenta.venta.fecha, hoy),
                    style: suave,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _Vence(cuenta: cuenta, hoy: hoy),
                  ),
                  derecha(formatearDolares(cuenta.venta.total), base),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      derecha(
                        formatearDolares(
                          cuenta.venta.total -
                              cuenta.venta.credito +
                              cuenta.abonado,
                        ),
                        suave,
                      ),
                      if (cuenta.reducido > 0)
                        derecha(
                          'Devuelto −${formatearDolares(cuenta.reducido)}',
                          tema.textTheme.bodySmall?.copyWith(
                            color: colores.onSurfaceVariant,
                            fontFeatures: cifras,
                          ),
                        ),
                    ],
                  ),
                  derecha(
                    formatearDolares(cuenta.debe),
                    base?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Vence extends StatelessWidget {
  const _Vence({required this.cuenta, required this.hoy});

  final CuentaPorCobrar cuenta;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final estado = cuenta.estado(hoy);
    final vence = cuenta.venta.vence;
    if (estado == EstadoCobro.pagada || vence == null) {
      return const ChipEstadoCobro(estado: EstadoCobro.pagada, texto: 'Pagada');
    }
    final fecha = formatearFechaCorta(vence, hoy);
    return ChipEstadoCobro(
      estado: estado,
      texto: estado == EstadoCobro.vencida ? 'Venció $fecha' : 'Vence $fecha',
    );
  }
}
