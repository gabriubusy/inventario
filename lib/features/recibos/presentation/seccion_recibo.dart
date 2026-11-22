import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/productos/presentation/con_etiqueta.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';

/// Picks the paper of the sale receipt; it is remembered.
class SeccionRecibo extends StatelessWidget {
  const SeccionRecibo({super.key, required this.recibos});

  final ControladorRecibos recibos;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: recibos,
    builder: (context, _) => ConEtiqueta(
      etiqueta: 'Papel del recibo',
      ayuda:
          'Alt+I imprime el recibo de la última venta, también desde Ventas '
          '(F7).\nSin impresora térmica, el PDF se guarda o se imprime.',
      child: Align(
        alignment: Alignment.centerLeft,
        child: SegmentedButton<FormatoRecibo>(
          showSelectedIcon: false,
          segments: [
            for (final formato in FormatoRecibo.values)
              ButtonSegment(value: formato, label: Text(formato.etiqueta)),
          ],
          selected: {recibos.formato},
          onSelectionChanged: (valor) =>
              unawaited(recibos.cambiarFormato(valor.first)),
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: context.espaciado.md),
            ),
          ),
        ),
      ),
    ),
  );
}
