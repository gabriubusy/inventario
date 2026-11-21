/// Keeps only the print of the vault's password, never the digits.
abstract interface class AlmacenClaveBoveda {
  /// Null while no password was ever set.
  Future<String?> leerHuella();

  Future<void> guardarHuella(String huella);
}
