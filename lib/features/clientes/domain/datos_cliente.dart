/// What the user fills in to create or edit a customer; already trimmed.
class DatosCliente {
  const DatosCliente({
    required this.nombre,
    this.telefono = '',
    this.nota = '',
  });

  final String nombre;
  final String telefono;
  final String nota;

  @override
  bool operator ==(Object other) =>
      other is DatosCliente &&
      other.nombre == nombre &&
      other.telefono == telefono &&
      other.nota == nota;

  @override
  int get hashCode => Object.hash(nombre, telefono, nota);
}
