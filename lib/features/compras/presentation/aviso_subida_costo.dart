import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/productos/domain/margen_de_lote.dart';

/// Amber note under the cost: it rose over the brand's last one. It only
/// warns; it never stops the line from being added.
class AvisoSubidaCosto extends StatelessWidget {
  const AvisoSubidaCosto({
    super.key,
    required this.subida,
    required this.anterior,
    required this.nuevo,
    this.precio,
    this.sugerido,
    this.precioSubido = false,
    this.onSubirPrecio,
  });

  /// Hundredths of a percent over [anterior].
  final int subida;

  /// Dollar hundredths per kg, l or und.
  final int anterior;
  final int nuevo;

  /// The brand's selling price now; null when it has none.
  final int? precio;

  /// The price that would keep the old margin; null if it can't be worked out.
  final int? sugerido;

  /// The price was already raised from here.
  final bool precioSubido;
  final VoidCallback? onSubirPrecio;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    final precio = this.precio;
    final margen = precio == null
        ? null
        : margenSobrePrecio(precio: precio, costo: nuevo);
    final estilo = tema.textTheme.bodyMedium?.copyWith(
      color: alertas.textoBajo,
    );
    final sugerido = this.sugerido;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: alertas.fondoBajo,
        borderRadius: BorderRadius.circular(espaciado.sm),
      ),
      child: Padding(
        padding: EdgeInsets.all(espaciado.md),
        child: Row(
          spacing: espaciado.lg,
          children: [
            Expanded(
              child: Text(
                'Subió ${textoPorcentaje(subida)}: antes '
                '${formatearDolares(anterior)}, ahora ${formatearDolares(nuevo)}'
                '${margen == null ? '.' : '. El margen queda en '
                          '${textoPorcentaje(margen)} (vendes a '
                          '${formatearDolares(precio!)}).'}',
                style: estilo,
              ),
            ),
            if (precioSubido)
              Text(
                'Precio a ${formatearDolares(sugerido!)} al guardar',
                style: estilo?.copyWith(fontWeight: FontWeight.w600),
              )
            else if (sugerido != null && onSubirPrecio != null)
              TextButton(
                onPressed: onSubirPrecio,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: espaciado.sm,
                  children: [
                    Text('Subir precio a ${formatearDolares(sugerido)}'),
                    TeclaAtajo('Alt+U', color: alertas.textoBajo),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
