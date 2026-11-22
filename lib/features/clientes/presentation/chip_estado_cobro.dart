import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';

/// Red when overdue and amber when due within the week, as in the payables.
class ChipEstadoCobro extends StatelessWidget {
  const ChipEstadoCobro({super.key, required this.estado, required this.texto});

  final EstadoCobro estado;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    final (fondo, tinta) = switch (estado) {
      EstadoCobro.vencida => (alertas.fondoAgotado, alertas.textoAgotado),
      EstadoCobro.porVencer => (alertas.fondoBajo, alertas.textoBajo),
      EstadoCobro.pagada || EstadoCobro.alDia => (
        colores.surfaceContainerHighest,
        colores.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(espaciado.xxl),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: espaciado.sm,
          vertical: espaciado.xs / 2,
        ),
        child: Text(
          texto,
          style: tema.textTheme.labelSmall?.copyWith(
            color: tinta,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
