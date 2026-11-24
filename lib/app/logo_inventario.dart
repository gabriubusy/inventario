import 'package:flutter/material.dart';

/// The shop's shield, the app's logo. A bitmap, so it is never shown much
/// taller than the file itself.
class LogoInventario extends StatelessWidget {
  const LogoInventario({super.key, this.tamano = 40});

  /// Width over height of the shield image.
  static const proporcion = 352 / 421;
  static const ruta = 'assets/logo/logo_cheches.png';

  /// Height; the width follows the shield's proportion.
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      ruta,
      height: tamano,
      width: tamano * proporcion,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: "Carnicería Cheche's",
    );
  }
}
