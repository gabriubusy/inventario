import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/textos_dinero.dart';
import 'package:inventario/features/caja/domain/caja.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/caja/presentation/desglose_medio.dart';
import 'package:inventario/features/movimientos/presentation/textos_movimiento.dart';

/// What the last closing left: a clear confirmation, not just a snackbar
/// that closes itself. Shown above "Abrir la caja" once the till is closed,
/// with the movements behind each figure so a difference can be looked
/// into after closing too.
class ResumenCierreCaja extends StatelessWidget {
  const ResumenCierreCaja({
    super.key,
    required this.cerrada,
    required this.esperado,
    required this.hoy,
    this.movimientos = const [],
  });

  final Caja cerrada;

  /// What there should have been of each way of paying, as of the close.
  final Map<MedioPago, int> esperado;
  final DateTime hoy;

  /// Every money movement of that till, to unfold each expected amount.
  final List<MovimientoCaja> movimientos;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    final fecha = cerrada.cerrada!;
    final medios = {...esperado.keys, ...cerrada.contado.keys};
    final cuadra = medios.every(
      (m) => (cerrada.contado[m] ?? 0) == (esperado[m] ?? 0),
    );
    return Card(
      child: Padding(
        padding: EdgeInsets.all(espaciado.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.sm,
          children: [
            Row(
              spacing: espaciado.sm,
              children: [
                Icon(
                  cuadra ? Icons.check_circle : Icons.error_outline,
                  color: cuadra ? alertas.textoBien : alertas.textoAgotado,
                ),
                Expanded(
                  child: Text(
                    'Caja cerrada · ${formatearFechaCorta(fecha, hoy)} a '
                    'las ${textoHora(fecha)}',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (medios.isEmpty)
              Text(
                'No se movió dinero en esa caja.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: colores.onSurfaceVariant,
                ),
              ),
            for (final medio in medios)
              _FilaMedio(
                medio: medio,
                esperado: esperado[medio] ?? 0,
                contado: cerrada.contado[medio] ?? 0,
                movimientos: movimientos,
                hoy: hoy,
              ),
            if (cerrada.nota.isNotEmpty)
              Text(
                cerrada.nota,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: colores.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilaMedio extends StatelessWidget {
  const _FilaMedio({
    required this.medio,
    required this.esperado,
    required this.contado,
    required this.movimientos,
    required this.hoy,
  });

  final MedioPago medio;
  final int esperado;
  final int contado;
  final List<MovimientoCaja> movimientos;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    final diferencia = contado - esperado;
    const cifras = [FontFeature.tabularFigures()];
    return Padding(
      padding: EdgeInsets.symmetric(vertical: espaciado.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(medio.etiqueta, style: tema.textTheme.bodyMedium),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Debería: ${textoEnMoneda(esperado, medio.moneda)}',
                  textAlign: TextAlign.right,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colores.onSurfaceVariant,
                    fontFeatures: cifras,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Contado: ${textoEnMoneda(contado, medio.moneda)}',
                  textAlign: TextAlign.right,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    fontFeatures: cifras,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  textoDiferencia(diferencia, medio.moneda),
                  textAlign: TextAlign.right,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: cifras,
                    color: diferencia == 0
                        ? colores.tertiary
                        : alertas.textoAgotado,
                  ),
                ),
              ),
            ],
          ),
          DesgloseMedio(medio: medio, movimientos: movimientos, hoy: hoy),
        ],
      ),
    );
  }
}
