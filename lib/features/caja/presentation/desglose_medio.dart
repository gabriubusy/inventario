import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/textos_dinero.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/movimientos/presentation/textos_movimiento.dart';

/// Where one way of paying's expected amount comes from, line by line, so
/// a shortfall can be hunted without leaving the close-out.
class DesgloseMedio extends StatefulWidget {
  const DesgloseMedio({
    super.key,
    required this.medio,
    required this.movimientos,
    required this.hoy,
  });

  final MedioPago medio;

  /// Every movement of the till; only those touching [medio] are shown.
  final List<MovimientoCaja> movimientos;
  final DateTime hoy;

  @override
  State<DesgloseMedio> createState() => _DesgloseMedioState();
}

class _DesgloseMedioState extends State<DesgloseMedio> {
  var _abierto = false;

  List<({MovimientoCaja movimiento, int monto})> get _lineas => [
    for (final m in widget.movimientos)
      if (m.montos[widget.medio] case final monto? when monto != 0)
        (movimiento: m, monto: monto),
  ];

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final lineas = _lineas;
    if (lineas.isEmpty) return const SizedBox.shrink();
    const cifras = [FontFeature.tabularFigures()];
    final suave = tema.textTheme.bodySmall?.copyWith(
      color: colores.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _abierto = !_abierto),
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: espaciado.sm),
              visualDensity: VisualDensity.compact,
            ),
            icon: Icon(
              _abierto ? Icons.expand_less : Icons.expand_more,
              size: 18,
            ),
            label: Text(
              _abierto
                  ? 'Ocultar de dónde sale'
                  : 'Ver de dónde sale (${lineas.length})',
            ),
          ),
        ),
        if (_abierto)
          Padding(
            padding: EdgeInsets.only(left: espaciado.sm, bottom: espaciado.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final linea in lineas)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: espaciado.xs / 2),
                    child: Row(
                      spacing: espaciado.sm,
                      children: [
                        Text(
                          '${formatearFechaCorta(linea.movimiento.fecha, widget.hoy)} '
                          '${textoHora(linea.movimiento.fecha)}',
                          style: suave?.copyWith(fontFeatures: cifras),
                        ),
                        Expanded(
                          child: Text(
                            '${linea.movimiento.tipo.etiqueta} · '
                            '${linea.movimiento.detalle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: suave,
                          ),
                        ),
                        Text(
                          textoConSigno(linea.monto, widget.medio.moneda),
                          style: suave?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: cifras,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
