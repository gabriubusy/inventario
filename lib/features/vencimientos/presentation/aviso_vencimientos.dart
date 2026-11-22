import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/vencimientos/domain/lote_que_vence.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';
import 'package:inventario/features/vencimientos/domain/por_vencer.dart';
import 'package:inventario/features/vencimientos/presentation/estilo_vencimiento.dart';

/// Home banner while some lot has expired or expires within 7 days: amber,
/// or red when something has expired or expires within 3 days.
class AvisoVencimientos extends StatelessWidget {
  const AvisoVencimientos({
    super.key,
    required this.existencias,
    required this.onVer,
    this.ahora = DateTime.now,
  });

  final ControladorExistencias existencias;
  final VoidCallback onVer;

  /// The clock, so tests can fix the day.
  final DateTime Function() ahora;

  static String _lotes(int n) => n == 1 ? '1 lote' : '$n lotes';

  /// "1 lote ya venció · 2 lotes vencen en 3 días o menos · 1 lote más esta semana".
  static String texto(List<LoteQueVence> lotes) {
    final vencidos = lotes.where((l) => l.nivel == NivelVencimiento.vencido);
    final urgentes = lotes.where((l) => l.nivel == NivelVencimiento.urgente);
    final pronto = lotes.where((l) => l.nivel == NivelVencimiento.pronto);
    final (a, b, c) = (vencidos.length, urgentes.length, pronto.length);
    return [
      if (a > 0) '${_lotes(a)} ${a == 1 ? 'ya venció' : 'ya vencieron'}',
      if (b > 0)
        '${_lotes(b)} ${b == 1 ? 'vence' : 'vencen'} en 3 días o menos',
      if (c > 0)
        '${_lotes(c)} ${a + b > 0 ? 'más ' : ''}'
            '${c == 1 ? 'vence' : 'vencen'} esta semana',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: existencias,
      builder: (context, _) {
        final cercanos = [
          for (final l in existencias.porVencer(ahora()))
            if (l.nivel != NivelVencimiento.lejano) l,
        ];
        if (cercanos.isEmpty) return const SizedBox.shrink();
        final cuenta = contarVencimientos(cercanos);
        final nivel = cuenta.rojos > 0
            ? NivelVencimiento.urgente
            : NivelVencimiento.pronto;
        final estilo = estiloDeVencimiento(context, nivel);
        final espaciado = context.espaciado;
        return ColoredBox(
          color: estilo.fondo,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: espaciado.xxl,
              vertical: espaciado.sm,
            ),
            child: Row(
              spacing: espaciado.md,
              children: [
                Icon(Icons.event_busy_outlined, color: estilo.texto),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Vence pronto: ',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: '${texto(cercanos)}.'),
                      ],
                    ),
                    style: TextStyle(color: estilo.texto),
                  ),
                ),
                TextButton(
                  onPressed: onVer,
                  style: TextButton.styleFrom(foregroundColor: estilo.texto),
                  child: Row(
                    spacing: espaciado.sm,
                    children: [
                      const Text('Ver en Productos'),
                      TeclaAtajo('F4', color: estilo.texto),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
