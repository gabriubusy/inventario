import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';

/// What a credit sale does: money into the till now and what stays owed.
class PanelCredito extends StatelessWidget {
  const PanelCredito({
    super.key,
    required this.entraAhora,
    required this.queda,
  });

  /// Dollar hundredths paid at this moment.
  final int entraAhora;

  /// Dollar hundredths left owing; 0 while the amount isn't enough to owe.
  final int queda;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final sinDeuda = queda <= 0;
    final alertas = context.coloresEstado;
    const cifras = [FontFeature.tabularFigures()];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sinDeuda ? alertas.fondoAgotado : colores.surfaceContainerLowest,
        border: Border.all(color: colores.outlineVariant),
        borderRadius: BorderRadius.circular(espaciado.md),
      ),
      child: Padding(
        padding: EdgeInsets.all(espaciado.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.xs,
          children: [
            _Linea('Entra a la caja ahora', formatearDolares(entraAhora)),
            _Linea('Queda por cobrar', formatearDolares(queda), fuerte: true),
            if (sinDeuda)
              Text(
                'Con ese abono ya no queda deuda: cóbrala como venta normal.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: alertas.textoAgotado,
                  fontFeatures: cifras,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea(this.texto, this.cifra, {this.fuerte = false});

  final String texto;
  final String cifra;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final estilo =
        (fuerte ? tema.textTheme.titleMedium : tema.textTheme.bodyLarge)
            ?.copyWith(
              fontWeight: fuerte ? FontWeight.w700 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
    return Row(
      children: [
        Expanded(child: Text(texto, style: estilo)),
        Text(cifra, style: estilo),
      ],
    );
  }
}
