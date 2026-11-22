import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/presentation/estilo_semaforo.dart';
import 'package:inventario/features/cierre_dia/presentation/punto_semaforo.dart';

/// One line of the end-of-day list: light, name and detail, the state or
/// figure, and the action it offers with its shortcut.
class FilaDelCierre extends StatelessWidget {
  const FilaDelCierre({
    super.key,
    required this.fila,
    this.numeroDeAtajo,
    this.onAccion,
  });

  static const _anchoEstado = 140.0;
  static const _anchoAccion = 150.0;

  final FilaCierre fila;

  /// The N of Alt+N; null when the line has no action.
  final int? numeroDeAtajo;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    final accion = fila.accion;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: espaciado.xl,
        vertical: espaciado.md,
      ),
      child: Row(
        spacing: espaciado.lg,
        children: [
          PuntoSemaforo(fila.semaforo),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fila.titulo,
                  style: tema.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  fila.detalle,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: colores.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (fila.valor case final valor?)
            Text(
              valor,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          SizedBox(
            width: _anchoEstado,
            child: Text(
              fila.estado,
              textAlign: TextAlign.right,
              style: tema.textTheme.labelLarge?.copyWith(
                color: fila.semaforo.texto(alertas),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            width: _anchoAccion,
            child: accion == null || onAccion == null
                ? null
                : Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onAccion,
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: espaciado.sm,
                        children: [
                          Text(accion.etiqueta),
                          if (numeroDeAtajo case final n?)
                            TeclaAtajo('Alt+$n', color: colores.primary),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
