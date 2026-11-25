import 'dart:math';

/// Six random digits, cryptographically: a code someone could use to reset
/// a PIN or the vault's password must not be guessable from the clock.
abstract final class GeneradorCodigo {
  static const longitud = 6;

  static String nuevo({Random? azar}) {
    final generador = azar ?? Random.secure();
    return List.generate(longitud, (_) => generador.nextInt(10)).join();
  }
}
