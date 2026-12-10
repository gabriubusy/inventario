import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/correo.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/recuperacion/domain/resultado_pedir_codigo.dart';

/// Configuración's "Recuperación por correo" block: the address, the
/// amber warning that it is the only way back in, and "Probar envío".
class SeccionCorreoRecuperacion extends StatefulWidget {
  const SeccionCorreoRecuperacion({
    super.key,
    required this.correo,
    required this.recuperacion,
    required this.onGuardar,
  });

  final TextEditingController correo;
  final ControladorRecuperacion recuperacion;
  final VoidCallback onGuardar;

  @override
  State<SeccionCorreoRecuperacion> createState() =>
      _SeccionCorreoRecuperacionState();
}

class _SeccionCorreoRecuperacionState extends State<SeccionCorreoRecuperacion> {
  var _probando = false;

  Future<void> _probar() async {
    final correo = widget.correo.text.trim();
    if (!correoValido(correo)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Escribe un correo válido primero')),
        );
      return;
    }
    setState(() => _probando = true);
    final resultado = await widget.recuperacion.pedirCodigo(
      correoDePrueba: correo,
    );
    if (!mounted) return;
    setState(() => _probando = false);
    final mensaje = switch (resultado) {
      CodigoEnviado() => 'El SMTP aceptó enviar el código de prueba',
      SinCorreoConfigurado() => 'Escribe un correo primero',
      EsperaParaReenviar(:final restante) =>
        'Espera ${restante.inSeconds + 1} s para probar otra vez',
      EnvioNoConfigurado() =>
        'El envío de correo no está configurado en este equipo',
      EnvioFallido(:final motivo) => 'No se envió: $motivo',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: espaciado.md,
      children: [
        TextField(
          controller: widget.correo,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => widget.onGuardar(),
          decoration: const InputDecoration(
            labelText: 'Correo de recuperación',
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colores.tertiaryContainer,
            borderRadius: BorderRadius.circular(espaciado.sm),
          ),
          child: Padding(
            padding: EdgeInsets.all(espaciado.md),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_outlined,
                  color: colores.onTertiaryContainer,
                ),
                SizedBox(width: espaciado.sm),
                Expanded(
                  child: Text(
                    'Es el único camino para recuperar el PIN o la contraseña '
                    'de la bóveda si se olvidan.',
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: colores.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: _probando ? null : () => unawaited(_probar()),
            child: _probando
                ? SizedBox.square(
                    dimension: espaciado.lg,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Probar envío'),
          ),
        ),
      ],
    );
  }
}
