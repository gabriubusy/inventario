/// A loose check for "someone@somewhere.tld"; not full RFC 5322, just
/// enough to catch an obvious typo before a recovery email is saved.
bool correoValido(String texto) => _formato.hasMatch(texto.trim());

final _formato = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
