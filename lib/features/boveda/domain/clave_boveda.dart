/// The vault's own password, apart from the login PIN. Build it with
/// [tryParse] so it is always [longitud] digits.
class ClaveBoveda {
  const ClaveBoveda._(this.digitos);

  static const longitud = 6;
  static final _formato = RegExp('^\\d{$longitud}\$');

  static ClaveBoveda? tryParse(String texto) =>
      _formato.hasMatch(texto) ? ClaveBoveda._(texto) : null;

  final String digitos;

  @override
  bool operator ==(Object other) =>
      other is ClaveBoveda && other.digitos == digitos;

  @override
  int get hashCode => digitos.hashCode;

  // Never print the digits in logs.
  @override
  String toString() => 'ClaveBoveda(******)';
}
