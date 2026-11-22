import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/productos/presentation/textos_producto.dart';
import 'package:inventario/features/vencimientos/domain/lote_que_vence.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';
import 'package:inventario/features/vencimientos/presentation/etiqueta_vence.dart';
import 'package:inventario/features/vencimientos/presentation/textos_vencimiento.dart';

/// "Por vencer" card of the home screen: lots that expire soon, soonest
/// first, with the days left and how much is there.
class ListaPorVencer extends StatelessWidget {
  const ListaPorVencer({super.key, required this.lotes, required this.hoy});

  /// Rows shown before "y N más".
  static const _filasVisibles = 8;

  final List<LoteQueVence> lotes;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    const cifras = [FontFeature.tabularFigures()];
    final suave = tema.textTheme.bodySmall?.copyWith(
      color: colores.onSurfaceVariant,
      fontFeatures: cifras,
    );
    final visibles = lotes.take(_filasVisibles).toList();
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(espaciado.lg),
            child: Text(
              'Por vencer',
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final l in visibles)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colores.outlineVariant)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: espaciado.lg,
                  vertical: espaciado.sm + 2,
                ),
                child: Row(
                  spacing: espaciado.md,
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: l.producto.nombre,
                              style: TextStyle(
                                fontWeight: l.nivel == NivelVencimiento.lejano
                                    ? FontWeight.w400
                                    : FontWeight.w600,
                              ),
                            ),
                            TextSpan(text: ' · ${l.lote.marca}', style: suave),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(textoDiaMes(l.vence), style: suave),
                    EtiquetaVence(fecha: l.vence, hoy: hoy, corta: true),
                    Text(
                      textoLote(l.producto, l.lote),
                      style: tema.textTheme.bodyMedium?.copyWith(
                        fontFeatures: cifras,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(espaciado.lg),
            child: Text(
              lotes.length > _filasVisibles
                  ? 'y ${lotes.length - _filasVisibles} más · lo que vence '
                        'primero se sugiere en Vender'
                  : 'Lo que vence primero se sugiere en Vender. Lo que no '
                        'tiene fecha no aparece aquí.',
              style: suave,
            ),
          ),
        ],
      ),
    );
  }
}
