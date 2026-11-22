import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/cierre_dia/domain/resumen_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/presentation/punto_semaforo.dart';

/// "Para cerrar": what is left of the day and the button that closes it.
class PanelParaCerrar extends StatelessWidget {
  const PanelParaCerrar({
    super.key,
    required this.resumen,
    required this.onCerrar,
    this.onBoveda,
  });

  final ResumenCierreDia resumen;

  /// Null when there is no till to count.
  final VoidCallback? onCerrar;

  /// Takes to the vault, which asks for its own password.
  final VoidCallback? onBoveda;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(espaciado.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.md,
          children: [
            Text(
              'Para cerrar',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final pendiente in resumen.paraCerrar)
              Row(
                spacing: espaciado.sm,
                children: [
                  PuntoSemaforo(pendiente.semaforo),
                  Expanded(child: Text(pendiente.texto)),
                ],
              ),
            Text(
              'Lo demás son avisos: no impiden cerrar.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: colores.onSurfaceVariant,
              ),
            ),
            if (resumen.hayBovedaPorContar && onBoveda != null)
              TextButton(
                onPressed: onBoveda,
                child: const Text('Ir a la bóveda'),
              ),
            FilledButton(
              onPressed: onCerrar,
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: espaciado.sm,
                children: [
                  const Text('Cerrar el día'),
                  TeclaAtajo('Ctrl+S', color: colores.onPrimary),
                ],
              ),
            ),
            Text(
              onCerrar == null
                  ? 'No hay una caja abierta que contar.'
                  : 'Cierra la caja contándola; después se puede deshacer.',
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
