import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';

abstract final class TemaApp {
  static const _granate = Color(0xFF8F1D2C);
  static const _gris = Color(0xFF6B6B72);
  static const _radio = BorderRadius.all(Radius.circular(8));

  /// Also for a card drawn behind a lazy list (see TablaKardex).
  static const radioTarjeta = BorderRadius.all(Radius.circular(12));

  static ThemeData claro() {
    // Fidelity keeps the primary close to the brand burgundy.
    final colores =
        ColorScheme.fromSeed(
          seedColor: _granate,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ).copyWith(
          // Fidelity darkens the seed; the chosen burgundy is used as it is.
          primary: _granate,
          onPrimary: Colors.white,
          secondary: _gris,
          onSecondary: Colors.white,
        );

    return ThemeData(
      colorScheme: colores,
      scaffoldBackgroundColor: colores.surfaceContainerLow,
      extensions: const [Espaciado.normal, ColoresEstado.normal],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colores.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radioTarjeta,
          side: BorderSide(color: colores.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colores.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radioTarjeta,
          side: BorderSide(color: colores.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: const OutlineInputBorder(borderRadius: _radio),
        enabledBorder: OutlineInputBorder(
          borderRadius: _radio,
          borderSide: BorderSide(color: colores.outlineVariant),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: _radio),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: colores.outlineVariant),
          ),
        ),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.fromHeight(48)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: _radio),
          ),
        ),
      ),
    );
  }
}
