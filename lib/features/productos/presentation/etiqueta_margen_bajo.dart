import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';

/// Amber pill that flags a margin under the limit.
class EtiquetaMargenBajo extends StatelessWidget {
  const EtiquetaMargenBajo({super.key});

  @override
  Widget build(BuildContext context) {
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: alertas.fondoBajo,
        borderRadius: BorderRadius.circular(espaciado.xxl),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: espaciado.sm,
          vertical: espaciado.xs / 2,
        ),
        child: Text(
          'Margen bajo',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: alertas.textoBajo, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
