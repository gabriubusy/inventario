import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';
import 'package:inventario/features/vencimientos/presentation/estilo_vencimiento.dart';
import 'package:inventario/features/vencimientos/presentation/textos_vencimiento.dart';

/// Pill with the days left, colored by how soon: "Vence en 6 días".
class EtiquetaVence extends StatelessWidget {
  const EtiquetaVence({
    super.key,
    required this.fecha,
    required this.hoy,
    this.corta = false,
  });

  final DateTime fecha;
  final DateTime hoy;

  /// "6 días" instead of "Vence en 6 días", for tables.
  final bool corta;

  @override
  Widget build(BuildContext context) {
    final dias = diasEntre(hoy, fecha);
    final estilo = estiloDeVencimiento(context, NivelVencimiento.deDias(dias));
    final espaciado = context.espaciado;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: estilo.fondo,
        borderRadius: BorderRadius.circular(espaciado.xxl),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: espaciado.sm + 2,
          vertical: espaciado.xs - 1,
        ),
        child: Text(
          corta ? textoQuedan(dias) : textoVence(dias),
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: estilo.texto, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
