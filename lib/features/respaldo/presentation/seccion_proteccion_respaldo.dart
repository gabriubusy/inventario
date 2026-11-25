import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/respaldo/application/controlador_respaldo.dart';
import 'package:inventario/features/respaldo/presentation/acciones_respaldo.dart';

/// "Proteger los respaldos con contraseña": the checkbox, the password
/// twice and the warning that a forgotten one cannot be recovered.
class SeccionProteccionRespaldo extends StatefulWidget {
  const SeccionProteccionRespaldo({super.key, required this.respaldo});

  final ControladorRespaldo respaldo;

  @override
  State<SeccionProteccionRespaldo> createState() =>
      _SeccionProteccionRespaldoState();
}

class _SeccionProteccionRespaldoState extends State<SeccionProteccionRespaldo> {
  final _contrasena = TextEditingController();
  final _repetir = TextEditingController();
  var _escribiendo = false;
  var _guardando = false;

  ControladorRespaldo get _respaldo => widget.respaldo;

  @override
  void dispose() {
    _contrasena.dispose();
    _repetir.dispose();
    super.dispose();
  }

  bool get _largoBien =>
      _contrasena.text.length >= ControladorRespaldo.largoMinimoContrasena;
  bool get _coinciden =>
      _repetir.text.isNotEmpty && _repetir.text == _contrasena.text;

  Future<void> _activar() async {
    if (!_largoBien || !_coinciden || _guardando) return;
    setState(() => _guardando = true);
    await _respaldo.activarProteccion(_contrasena.text);
    if (!mounted) return;
    _contrasena.clear();
    _repetir.clear();
    setState(() {
      _guardando = false;
      _escribiendo = false;
    });
  }

  void _cambiar(bool? marcado) {
    if (_respaldo.protegido) {
      unawaited(_respaldo.quitarProteccion());
    } else {
      setState(() => _escribiendo = marcado ?? false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    final apagado = tema.colorScheme.onSurfaceVariant;
    return ListenableBuilder(
      listenable: _respaldo,
      builder: (context, _) {
        final protegido = _respaldo.protegido;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.sm,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: espaciado.sm,
              children: [
                Checkbox(value: protegido || _escribiendo, onChanged: _cambiar),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: espaciado.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Proteger los respaldos con contraseña',
                          style: tema.textTheme.titleSmall,
                        ),
                        Text(
                          protegido
                              ? 'Los respaldos nuevos llevan contraseña; se pide al '
                                    'restaurar, nunca al respaldar.'
                              : 'Se protegen los respaldos nuevos; los anteriores '
                                    'siguen sin contraseña.',
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: apagado,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (protegido && _respaldo.faltaContrasena)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: () =>
                      unawaited(pedirContrasenaDeRespaldos(context, _respaldo)),
                  child: const Text('Escribir la contraseña de esta sesión'),
                ),
              ),
            if (_escribiendo && !protegido) ...[
              Wrap(
                spacing: espaciado.md,
                runSpacing: espaciado.md,
                crossAxisAlignment: WrapCrossAlignment.start,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: _contrasena,
                      obscureText: true,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        helperText:
                            'Mínimo ${ControladorRespaldo.largoMinimoContrasena} '
                            'caracteres.',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: _repetir,
                      obscureText: true,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => unawaited(_activar()),
                      decoration: InputDecoration(
                        labelText: 'Repetir contraseña',
                        helperText: _repetir.text.isEmpty
                            ? null
                            : _coinciden
                            ? 'Coinciden'
                            : 'No coinciden',
                        helperStyle: TextStyle(
                          color: _coinciden
                              ? alertas.textoBien
                              : alertas.textoAgotado,
                        ),
                      ),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: _largoBien && _coinciden && !_guardando
                        ? () => unawaited(_activar())
                        : null,
                    child: const Text('Activar protección'),
                  ),
                ],
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: alertas.fondoBajo,
                  borderRadius: TemaApp.radioTarjeta,
                ),
                child: Padding(
                  padding: EdgeInsets.all(espaciado.md),
                  child: Text(
                    'Si olvidas esta contraseña, el respaldo no se puede '
                    'abrir. Nadie puede recuperarla, ni siquiera nosotros. '
                    'Anótala en un sitio seguro antes de activarla.',
                    style: TextStyle(color: alertas.textoBajo),
                  ),
                ),
              ),
            ],
            if (protegido)
              Text(
                'La contraseña no se guarda en el disco: tras cerrar la app '
                'se vuelve a pedir una vez para seguir respaldando solo.',
                style: tema.textTheme.bodySmall?.copyWith(color: apagado),
              ),
          ],
        );
      },
    );
  }
}
