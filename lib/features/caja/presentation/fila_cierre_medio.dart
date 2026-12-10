import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/textos_dinero.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/caja/presentation/desglose_medio.dart';

/// One way of paying while closing the till: what there should be, what was
/// counted, the difference and, unfolded, where the expected amount comes
/// from, so a shortfall can be looked into right there.
class FilaCierreMedio extends StatelessWidget {
  const FilaCierreMedio({
    super.key,
    required this.medio,
    required this.esperado,
    required this.contado,
    required this.controller,
    required this.movimientos,
    required this.hoy,
  });

  final MedioPago medio;
  final int esperado;

  /// Null while that way was not counted yet.
  final int? contado;
  final TextEditingController controller;
  final List<MovimientoCaja> movimientos;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    const cifras = [FontFeature.tabularFigures()];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: espaciado.md,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                medio.etiqueta,
                style: tema.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                'Debería: ${textoEnMoneda(esperado, medio.moneda)}',
                textAlign: TextAlign.right,
                style: tema.textTheme.bodyMedium?.copyWith(
                  fontFeatures: cifras,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: TextField(
                controller: controller,
                textAlign: TextAlign.right,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9.,-]')),
                ],
                decoration: InputDecoration(
                  labelText: 'Contado',
                  isDense: true,
                  prefixText: medio.moneda == Moneda.dolares ? r'$ ' : 'Bs ',
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: contado == null
                  ? Text(
                      'Sin contar',
                      textAlign: TextAlign.right,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: colores.onSurfaceVariant,
                      ),
                    )
                  : _Diferencia(
                      diferencia: contado! - esperado,
                      moneda: medio.moneda,
                    ),
            ),
          ],
        ),
        DesgloseMedio(medio: medio, movimientos: movimientos, hoy: hoy),
      ],
    );
  }
}

class _Diferencia extends StatelessWidget {
  const _Diferencia({required this.diferencia, required this.moneda});

  final int diferencia;
  final Moneda moneda;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Text(
      textoDiferencia(diferencia, moneda),
      textAlign: TextAlign.right,
      style: tema.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: diferencia == 0
            ? tema.colorScheme.tertiary
            : context.coloresEstado.textoAgotado,
      ),
    );
  }
}
