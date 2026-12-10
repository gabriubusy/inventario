import 'package:flutter/material.dart';

/// Colours of one row of a table. The chosen row is filled with the accent
/// colour and its text turns white, so what ↑/↓ moves is seen from afar.
@immutable
class ColoresFila {
  const ColoresFila._({
    required this.elegida,
    required this.fondo,
    required this.texto,
    required this.suave,
    required this.raya,
    required this.linea,
  });

  factory ColoresFila.de(BuildContext context, {required bool elegida}) {
    final colores = Theme.of(context).colorScheme;
    if (!elegida) {
      return ColoresFila._(
        elegida: false,
        fondo: null,
        texto: colores.onSurface,
        suave: colores.onSurfaceVariant,
        raya: Colors.transparent,
        linea: colores.outlineVariant,
      );
    }
    final blanco = colores.onPrimary;
    return ColoresFila._(
      elegida: true,
      fondo: colores.primary,
      texto: blanco,
      suave: blanco.withValues(alpha: _suave),
      raya: colores.primary,
      linea: colores.primary,
    );
  }

  /// Secondary text stays softer, now over the accent colour.
  static const _suave = 0.78;

  final bool elegida;

  /// Null on a plain row, which keeps the card's own background.
  final Color? fondo;
  final Color texto;
  final Color suave;

  /// The stripe down the left of the chosen row.
  final Color raya;

  /// The line between rows; it disappears into the chosen one.
  final Color linea;

  /// Background and borders of the row.
  BoxDecoration decoracion({bool conRaya = true}) => BoxDecoration(
    color: fondo,
    border: Border(
      top: BorderSide(color: linea),
      left: conRaya ? BorderSide(color: raya, width: _raya) : BorderSide.none,
    ),
  );

  static const _raya = 3.0;
}
