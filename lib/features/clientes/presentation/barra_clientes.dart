import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/tecla_atajo.dart';

/// Header of the customers screen: back, title and the two main actions.
class BarraClientes extends StatelessWidget {
  const BarraClientes({
    super.key,
    required this.onVolver,
    required this.onNuevo,
    required this.onAbonar,
  });

  final VoidCallback onVolver;
  final VoidCallback onNuevo;

  /// Null while there is no customer owing to charge.
  final VoidCallback? onAbonar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colores.surface,
        border: Border(bottom: BorderSide(color: colores.outlineVariant)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: espaciado.xxl,
          vertical: espaciado.md,
        ),
        child: Row(
          spacing: espaciado.md,
          children: [
            const BotonMenuApp(),
            TextButton.icon(
              onPressed: onVolver,
              icon: const Icon(Icons.arrow_back),
              label: Row(
                spacing: espaciado.sm,
                children: [
                  const Text('Inicio'),
                  TeclaAtajo('Esc', color: colores.onSurfaceVariant),
                ],
              ),
            ),
            Expanded(
              child: Text(
                'Clientes y cuentas por cobrar',
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onNuevo,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
              icon: const Icon(Icons.person_add_alt),
              label: Row(
                spacing: espaciado.sm,
                children: [
                  const Text('Nuevo cliente'),
                  TeclaAtajo('Ctrl+N', color: colores.onSurfaceVariant),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onAbonar,
              // The full-width minimum of the theme would not fit in a Row.
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              icon: const Icon(Icons.payments_outlined),
              label: Row(
                spacing: espaciado.sm,
                children: [
                  const Text('Cobrar abono'),
                  TeclaAtajo('Alt+P', color: colores.onPrimary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
