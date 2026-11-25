import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';

/// Asks for a backup password. [intentar] checks it: true closes the
/// window, false leaves it open with [errorTexto] so the user tries again.
class DialogoContrasenaRespaldo extends StatefulWidget {
  const DialogoContrasenaRespaldo({
    super.key,
    required this.titulo,
    required this.detalle,
    required this.errorTexto,
    required this.intentar,
    this.archivo,
    this.accion = 'Aceptar',
    this.aviso,
  });

  final String titulo;

  /// File name shown under the title, when a file is involved.
  final String? archivo;
  final String detalle;
  final String errorTexto;
  final String accion;

  /// A second, softer note under the field.
  final String? aviso;
  final Future<bool> Function(String contrasena) intentar;

  @override
  State<DialogoContrasenaRespaldo> createState() =>
      _DialogoContrasenaRespaldoState();
}

class _DialogoContrasenaRespaldoState extends State<DialogoContrasenaRespaldo> {
  final _campo = TextEditingController();
  var _error = false;
  var _trabajando = false;

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  Future<void> _aceptar() async {
    if (_trabajando || _campo.text.isEmpty) return;
    setState(() {
      _trabajando = true;
      _error = false;
    });
    final bien = await widget.intentar(_campo.text);
    if (!mounted) return;
    if (bien) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _trabajando = false;
      _error = true;
    });
    _campo.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _campo.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final apagado = tema.colorScheme.onSurfaceVariant;
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.md,
          children: [
            if (widget.archivo != null)
              Text(
                widget.archivo!,
                style: tema.textTheme.bodyMedium?.copyWith(color: apagado),
              ),
            Text(widget.detalle),
            TextField(
              controller: _campo,
              autofocus: true,
              obscureText: true,
              enabled: !_trabajando,
              onChanged: (_) {
                if (_error) setState(() => _error = false);
              },
              onSubmitted: (_) => unawaited(_aceptar()),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                errorText: _error ? widget.errorTexto : null,
              ),
            ),
            if (widget.aviso != null)
              Text(
                widget.aviso!,
                style: tema.textTheme.bodySmall?.copyWith(color: apagado),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _trabajando ? null : () => Navigator.of(context).pop(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: espaciado.sm,
            children: [
              const Text('Cancelar'),
              TeclaAtajo('Esc', color: tema.colorScheme.primary),
            ],
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _trabajando ? null : () => unawaited(_aceptar()),
          child: _trabajando
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: espaciado.sm,
                  children: [
                    Text(widget.accion),
                    TeclaAtajo('Enter', color: tema.colorScheme.onPrimary),
                  ],
                ),
        ),
      ],
    );
  }
}
