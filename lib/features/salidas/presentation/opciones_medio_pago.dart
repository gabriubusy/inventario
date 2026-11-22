import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/medio_pago.dart';

/// Alt+1… picks the way of paying, in [MedioPago.values] order.
const teclasMedioPago = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
];

/// "Efectivo $ · Alt+1" per way offered, for its label's hover help.
String ayudaMediosPago([List<MedioPago> medios = MedioPago.values]) =>
    [for (final m in medios) '${m.etiqueta} · Alt+${m.index + 1}'].join('\n');

class OpcionesMedioPago extends StatelessWidget {
  const OpcionesMedioPago({
    super.key,
    required this.elegido,
    required this.onElegir,
    this.medios = MedioPago.values,
    this.aCredito = false,
    this.onCredito,
  });

  static const _anchoMinimo = 180.0;
  static const _maximoPorFila = 3;

  final MedioPago elegido;
  final ValueChanged<MedioPago> onElegir;

  /// The ways offered; each keeps its Alt+number from [MedioPago.values].
  final List<MedioPago> medios;

  /// "A crédito" is offered after the ways of paying when given.
  final VoidCallback? onCredito;
  final bool aCredito;

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    // As many per row as fit; the last row may be shorter (5 ways of
    // refunding would otherwise stack one per line).
    return LayoutBuilder(
      builder: (context, limites) {
        final caben = math.max(
          1,
          ((limites.maxWidth + espaciado.sm) / (_anchoMinimo + espaciado.sm))
              .floor(),
        );
        final porFila = math.min(caben, _maximoPorFila);
        final ancho =
            (limites.maxWidth - espaciado.sm * (porFila - 1)) / porFila;
        return Wrap(
          spacing: espaciado.sm,
          runSpacing: espaciado.sm,
          children: [
            for (final medio in medios)
              SizedBox(
                width: ancho,
                child: _OpcionPago(
                  etiqueta: medio.etiqueta,
                  elegido: medio == elegido,
                  onElegir: () => onElegir(medio),
                ),
              ),
            if (onCredito case final onCredito?)
              SizedBox(
                width: ancho,
                child: _OpcionPago(
                  etiqueta: 'A crédito',
                  elegido: aCredito,
                  onElegir: onCredito,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OpcionPago extends StatelessWidget {
  const _OpcionPago({
    required this.etiqueta,
    required this.elegido,
    required this.onElegir,
  });

  static const _alto = 52.0;

  final String etiqueta;
  final bool elegido;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return ExcludeFocus(
      child: OutlinedButton(
        onPressed: onElegir,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(_alto),
          backgroundColor: elegido
              ? colores.primary.withValues(alpha: 0.10)
              : null,
          side: BorderSide(
            color: elegido ? colores.primary : colores.outlineVariant,
            width: elegido ? 2 : 1,
          ),
        ),
        child: Text(
          etiqueta,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colores.onSurface,
            fontWeight: elegido ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// Alt+7 offers the sale on credit, after the six ways of paying.
const teclaCredito = LogicalKeyboardKey.digit7;
