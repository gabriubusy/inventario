import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/salidas/domain/modo_venta.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';
import 'package:inventario/features/vencimientos/domain/pista_vencimiento.dart';
import 'package:inventario/features/vencimientos/presentation/estilo_vencimiento.dart';
import 'package:inventario/features/vencimientos/presentation/textos_vencimiento.dart';

/// Under the brand picker: which brand expires first, so it is sold first.
class PistaVencimientoVenta extends StatelessWidget {
  const PistaVencimientoVenta({
    super.key,
    required this.producto,
    required this.lote,
    required this.modo,
    required this.hoy,
  });

  final Producto producto;

  /// Index of the chosen brand lot.
  final int lote;
  final ModoVenta? modo;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final pista = pistaDeVencimiento(producto, lote, modo, hoy);
    if (pista == null) return const SizedBox.shrink();
    final estilo = estiloDeVencimiento(
      context,
      NivelVencimiento.deDias(pista.dias),
    );
    final primero = producto.lotes[pista.indice];
    final cuando =
        '${textoDiasPista(pista.dias)} (${primero.marca}, '
        '${textoDiaMes(pista.vence)})';
    final espaciado = context.espaciado;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: estilo.fondo,
        borderRadius: BorderRadius.circular(espaciado.sm),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: espaciado.md,
          vertical: espaciado.sm,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: pista.esLaElegida
                    ? 'Esta vence primero · ${textoDiasPista(pista.dias)}'
                    : 'Otra vence primero · $cuando',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text: pista.esLaElegida
                    ? ' (${primero.marca}, ${textoDiaMes(pista.vence)}).'
                    : '. Véndela antes.',
              ),
            ],
          ),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: estilo.texto),
        ),
      ),
    );
  }
}
