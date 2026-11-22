import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/features/vencimientos/domain/nivel_vencimiento.dart';

/// Colors of an expiry level: red, amber or neutral grey.
({Color fondo, Color texto}) estiloDeVencimiento(
  BuildContext context,
  NivelVencimiento nivel,
) {
  final alertas = context.coloresEstado;
  final colores = Theme.of(context).colorScheme;
  return switch (nivel) {
    NivelVencimiento.vencido || NivelVencimiento.urgente => (
      fondo: alertas.fondoAgotado,
      texto: alertas.textoAgotado,
    ),
    NivelVencimiento.pronto => (
      fondo: alertas.fondoBajo,
      texto: alertas.textoBajo,
    ),
    NivelVencimiento.lejano => (
      fondo: colores.surfaceContainerHighest,
      texto: colores.onSurfaceVariant,
    ),
  };
}
