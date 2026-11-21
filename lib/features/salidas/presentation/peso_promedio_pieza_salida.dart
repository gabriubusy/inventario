import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';

/// The weight a whole piece is sold at, shown instead of the weight field.
/// Enter sells it as is; "Cambiar peso" brings the field back.
class PesoPromedioPiezaSalida extends StatelessWidget {
  const PesoPromedioPiezaSalida({
    super.key,
    required this.peso,
    required this.focusNode,
    required this.onEnviar,
    required this.onCambiar,
  });

  /// "4,25 kg", already formatted.
  final String peso;

  /// The one the quantity field would have, so focus lands here.
  final FocusNode focusNode;
  final VoidCallback onEnviar;
  final VoidCallback onCambiar;

  KeyEventResult _alPulsarTecla(FocusNode _, KeyEvent evento) {
    if (evento is! KeyDownEvent) return KeyEventResult.ignored;
    final tecla = evento.logicalKey;
    if (tecla != LogicalKeyboardKey.enter &&
        tecla != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    onEnviar();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return Focus(
      focusNode: focusNode,
      onKeyEvent: _alPulsarTecla,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: colores.outlineVariant),
          borderRadius: BorderRadius.circular(espaciado.sm),
        ),
        child: Padding(
          padding: EdgeInsets.all(espaciado.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Peso de la pieza entera',
                style: tema.textTheme.labelMedium?.copyWith(
                  color: colores.onSurfaceVariant,
                ),
              ),
              Text(
                peso,
                style: tema.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Promedio de las piezas',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onCambiar,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: espaciado.sm,
                      children: [
                        const Text('Cambiar peso'),
                        TeclaAtajo('Alt+W', color: colores.onSurfaceVariant),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
