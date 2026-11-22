import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';

/// Where a payment goes and what it leaves: the sale it is applied to,
/// the customer's debt before and after, and what enters the till.
class AplicacionAbono extends StatelessWidget {
  const AplicacionAbono({
    super.key,
    required this.cuenta,
    required this.numero,
    required this.cubre,
    required this.deuda,
    required this.otras,
    required this.entra,
  });

  final CuentaPorCobrar cuenta;

  /// "V-004", the sale's ticket number.
  final String numero;

  /// Dollar hundredths the typed amount covers; null while not valid.
  final int? cubre;

  /// All the customer owes now, in dollar hundredths.
  final int deuda;

  /// More sales owe, so Alt+F can pick another.
  final bool otras;

  /// What goes into the till, already formatted; null while unknown.
  final String? entra;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final estilo = tema.textTheme.bodyMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final paga = cubre ?? 0;
    final excede = paga > cuenta.debe + 1;
    final quedaraPagada = !excede && paga >= cuenta.debe - 1 && paga > 0;
    final despues = excede ? deuda : deuda - paga.clamp(0, cuenta.debe);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colores.surfaceContainerLowest,
        border: Border.all(color: colores.outlineVariant),
        borderRadius: BorderRadius.circular(espaciado.md),
      ),
      child: Padding(
        padding: EdgeInsets.all(espaciado.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.xs,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Se aplica a $numero · debe ${formatearDolares(cuenta.debe)}'
                    '${otras ? ' · Alt+F otra factura' : ''}',
                    style: estilo,
                  ),
                ),
                if (quedaraPagada)
                  Text(
                    'Quedará pagada',
                    style: estilo?.copyWith(
                      color: context.coloresEstado.textoBien,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            Text(
              'Antes → después  ${formatearDolares(deuda)} → '
              '${formatearDolares(despues)}',
              style: estilo?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (entra != null) Text('Entra a la caja  $entra', style: estilo),
          ],
        ),
      ),
    );
  }
}
