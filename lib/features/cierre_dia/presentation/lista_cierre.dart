import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/resumen_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/presentation/fila_del_cierre.dart';

/// The vertical list of the day, in its three blocks.
class ListaCierre extends StatelessWidget {
  const ListaCierre({super.key, required this.resumen, required this.acciones});

  final ResumenCierreDia resumen;

  /// What each action does; an action missing here shows no button.
  final Map<AccionCierre, VoidCallback> acciones;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final numeradas = [
      for (final f in resumen.conAccion)
        if (acciones.containsKey(f.accion)) f,
    ];
    int? numeroDe(FilaCierre fila) {
      final i = numeradas.indexOf(fila);
      return i < 0 ? null : i + 1;
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final grupo in GrupoCierre.values) ...[
            ColoredBox(
              color: colores.surfaceContainerLow,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: espaciado.xl,
                  vertical: espaciado.sm,
                ),
                child: Text(
                  grupo.titulo,
                  style: tema.textTheme.labelMedium?.copyWith(
                    color: colores.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            for (final fila in resumen.delGrupo(grupo)) ...[
              Divider(height: 1, color: colores.outlineVariant),
              FilaDelCierre(
                fila: fila,
                numeroDeAtajo: numeroDe(fila),
                onAccion: acciones[fila.accion],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
