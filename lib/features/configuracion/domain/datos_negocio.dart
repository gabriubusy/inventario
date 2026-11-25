/// The shop's own details, printed on the PDF reports.
class DatosNegocio {
  const DatosNegocio({
    this.nombre = '',
    this.rif = '',
    this.direccion = '',
    this.telefono = '',
    this.correoRecuperacion = '',
  });

  /// Where a new install starts for this shop, a one-off: a different
  /// install would get its own address instead.
  static const correoRecuperacionInicial = 'chechetores73@gmail.com';

  /// What a new install starts with: this shop's name, RIF and recovery
  /// email.
  static const inicial = DatosNegocio(
    nombre: "Carnicería Cheche's",
    rif: 'V-27782015-0',
    correoRecuperacion: correoRecuperacionInicial,
  );

  final String nombre;
  final String rif;
  final String direccion;
  final String telefono;

  /// Where the code to recover the PIN or the vault's password is sent;
  /// the only way back in if either is forgotten.
  final String correoRecuperacion;

  bool get vacio =>
      nombre.isEmpty && rif.isEmpty && direccion.isEmpty && telefono.isEmpty;

  /// "Charcutería La Esquina · RIF J-40123456-7 · 0414-1234567"; empty
  /// parts are left out.
  String get encabezado => [
    nombre,
    if (rif.isNotEmpty) 'RIF $rif',
    direccion,
    telefono,
  ].where((parte) => parte.isNotEmpty).join(' · ');

  @override
  bool operator ==(Object other) =>
      other is DatosNegocio &&
      other.nombre == nombre &&
      other.rif == rif &&
      other.direccion == direccion &&
      other.telefono == telefono &&
      other.correoRecuperacion == correoRecuperacion;

  @override
  int get hashCode =>
      Object.hash(nombre, rif, direccion, telefono, correoRecuperacion);
}
