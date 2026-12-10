import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/kardex/presentation/fila_historial.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';

/// One page of the whole history. A page is short enough to build at once.
class TablaHistorial extends StatelessWidget {
  const TablaHistorial({
    super.key,
    required this.movimientos,
    required this.hoy,
    required this.onProducto,
  });

  final List<Movimiento> movimientos;
  final DateTime hoy;
  final ValueChanged<String> onProducto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final encabezado = tema.textTheme.labelSmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    Widget derecha(String texto) =>
        Text(texto, textAlign: TextAlign.right, style: encabezado);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tema.colorScheme.surface,
        border: Border.all(color: tema.colorScheme.outlineVariant),
        borderRadius: TemaApp.radioTarjeta,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: espaciado.lg,
              vertical: espaciado.md,
            ),
            child: ColumnasHistorial(
              fecha: Text('FECHA', style: encabezado),
              tipo: Text('MOVIMIENTO', style: encabezado),
              producto: Text('PRODUCTO', style: encabezado),
              detalle: Text('DETALLE', style: encabezado),
              entra: derecha('ENTRA'),
              sale: derecha('SALE'),
            ),
          ),
          if (movimientos.isEmpty)
            Padding(
              padding: EdgeInsets.all(espaciado.xl),
              child: Text(
                'Sin movimientos con estos filtros',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          for (final m in movimientos)
            FilaHistorial(movimiento: m, hoy: hoy, onProducto: onProducto),
        ],
      ),
    );
  }
}
