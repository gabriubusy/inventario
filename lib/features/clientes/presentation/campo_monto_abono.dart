import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/espaciado.dart';

/// The amount of a payment in the currency of its way of paying, with what
/// it is worth in dollars when that is another currency.
class CampoMontoAbono extends StatelessWidget {
  const CampoMontoAbono({
    super.key,
    required this.controlador,
    required this.foco,
    required this.simbolo,
    required this.equivale,
    required this.onEnter,
  });

  final TextEditingController controlador;
  final FocusNode foco;
  final String simbolo;
  final String? equivale;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    return Row(
      spacing: espaciado.md,
      children: [
        Expanded(
          child: TextField(
            controller: controlador,
            focusNode: foco,
            autofocus: true,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: 'Monto en $simbolo',
              hintText: 'Vacío = paga todo',
            ),
            onSubmitted: (_) => onEnter(),
          ),
        ),
        if (equivale != null)
          Text(equivale!, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
