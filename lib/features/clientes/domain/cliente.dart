/// A customer who can buy on credit.
class Cliente {
  const Cliente({
    required this.id,
    required this.nombre,
    this.telefono = '',
    this.nota = '',
  });

  final String id;

  /// Unique ignoring case and accents.
  final String nombre;

  /// Optional fields are empty strings when not given.
  final String telefono;
  final String nota;

  Cliente copyWith({
    String? id,
    String? nombre,
    String? telefono,
    String? nota,
  }) => Cliente(
    id: id ?? this.id,
    nombre: nombre ?? this.nombre,
    telefono: telefono ?? this.telefono,
    nota: nota ?? this.nota,
  );

  @override
  bool operator ==(Object other) =>
      other is Cliente &&
      other.id == id &&
      other.nombre == nombre &&
      other.telefono == telefono &&
      other.nota == nota;

  @override
  int get hashCode => Object.hash(id, nombre, telefono, nota);
}
