import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/fecha_numerica.dart';
import 'package:inventario/features/vencimientos/presentation/etiqueta_vence.dart';
import 'package:inventario/features/vencimientos/presentation/formato_fecha.dart';

/// "Vence" of one brand row: dd/mm/aaaa, empty when the goods don't expire,
/// with how many days are left next to it.
class CampoVence extends StatelessWidget {
  const CampoVence({super.key, required this.controller, this.enUso});

  /// Width of the field; the days-left chip sits beside it.
  static const ancho = 160.0;

  final TextEditingController controller;

  /// Asked at validation time; an untouched row is not validated.
  final bool Function()? enUso;

  String? _validar(String? texto) {
    final vacio = texto == null || texto.trim().isEmpty;
    if (vacio || (enUso != null && !enUso!())) return null;
    return leerFechaNumerica(texto) == null ? 'Fecha no válida' : null;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: espaciado.md,
      children: [
        SizedBox(
          width: ancho,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.datetime,
            inputFormatters: const [FormatoFecha()],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Vence (opcional)',
              hintText: 'dd/mm/aaaa',
            ),
            validator: _validar,
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: espaciado.md),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final fecha = leerFechaNumerica(controller.text);
              if (fecha == null) {
                return Text(
                  'Vacío = no vence',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                );
              }
              return EtiquetaVence(fecha: fecha, hoy: DateTime.now());
            },
          ),
        ),
      ],
    );
  }
}
