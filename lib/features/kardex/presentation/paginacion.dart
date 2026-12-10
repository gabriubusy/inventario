import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';

/// How many rows there are and which page is on screen, with its arrows.
class Paginacion extends StatelessWidget {
  const Paginacion({
    super.key,
    required this.numero,
    required this.paginas,
    required this.total,
    required this.onNumero,
  });

  final int numero;
  final int paginas;

  /// Rows in the whole filtered list, not just this page.
  final int total;
  final ValueChanged<int> onNumero;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final suave = tema.textTheme.bodySmall?.copyWith(
      color: colores.onSurfaceVariant,
    );
    return Row(
      spacing: espaciado.sm,
      children: [
        Text(total == 1 ? '1 movimiento' : '$total movimientos', style: suave),
        const Spacer(),
        Text('Página $numero de $paginas', style: suave),
        IconButton(
          onPressed: numero > 1 ? () => onNumero(numero - 1) : null,
          tooltip: 'Anterior (Alt+←)',
          icon: const Icon(Icons.chevron_left),
        ),
        IconButton(
          onPressed: numero < paginas ? () => onNumero(numero + 1) : null,
          tooltip: 'Siguiente (Alt+→)',
          icon: const Icon(Icons.chevron_right),
        ),
        TeclaAtajo('Alt+←/→', color: colores.onSurfaceVariant),
      ],
    );
  }
}
