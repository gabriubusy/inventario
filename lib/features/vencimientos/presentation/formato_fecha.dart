import 'package:flutter/services.dart';

/// Types a date as dd/mm/aaaa: the slashes appear by themselves, and
/// "5/" becomes "05/". Deleting is left alone.
class FormatoFecha extends TextInputFormatter {
  const FormatoFecha();

  /// The text for what was typed; also used by tests.
  static String dar(String crudo, {bool conSeparadorFinal = true}) {
    final grupos = <String>[];
    var actual = '';
    for (final c in crudo.split('')) {
      final digito = c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
      if (digito) {
        actual += c;
        if (grupos.length < 2 && actual.length == 2) {
          grupos.add(actual);
          actual = '';
        } else if (grupos.length == 2 && actual.length == 4) {
          grupos.add(actual);
          return grupos.join('/');
        }
      } else if (actual.isNotEmpty && grupos.length < 2) {
        grupos.add(actual.padLeft(2, '0'));
        actual = '';
      }
    }
    final partes = [...grupos, if (actual.isNotEmpty) actual];
    final texto = partes.join('/');
    final sigue = actual.isEmpty && grupos.isNotEmpty && grupos.length < 3;
    return sigue && conSeparadorFinal ? '$texto/' : texto;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue anterior,
    TextEditingValue nuevo,
  ) {
    final borrando = nuevo.text.length < anterior.text.length;
    final texto = borrando
        ? nuevo.text.replaceAll(RegExp(r'[^0-9/]'), '')
        : dar(nuevo.text);
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}
