import 'package:inventario/core/medio_pago.dart';

/// The vault between two counts: what it started with and, once closed,
/// what was counted of each way of paying.
class PeriodoBoveda {
  const PeriodoBoveda({
    this.id = '',
    required this.abierta,
    this.fondo = const {},
    this.cerrada,
    this.contado = const {},
    this.nota = '',
  });

  /// Empty until the repository stores it.
  final String id;
  final DateTime abierta;

  /// What there was of each way of paying when it opened, in hundredths.
  final Map<MedioPago, int> fondo;

  /// Null while it is open.
  final DateTime? cerrada;
  final Map<MedioPago, int> contado;
  final String nota;

  bool get estaAbierto => cerrada == null;

  /// Whether [fecha] falls while this period was open.
  bool incluye(DateTime fecha) {
    final cerrada = this.cerrada;
    return !fecha.isBefore(abierta) &&
        (cerrada == null || !fecha.isAfter(cerrada));
  }

  PeriodoBoveda conId(String id) => _copia(id: id);

  PeriodoBoveda cerradoCon({
    required DateTime fecha,
    required Map<MedioPago, int> contado,
    String nota = '',
  }) => _copia(cerrada: fecha, contado: contado, nota: nota);

  PeriodoBoveda _copia({
    String? id,
    DateTime? cerrada,
    Map<MedioPago, int>? contado,
    String? nota,
  }) => PeriodoBoveda(
    id: id ?? this.id,
    abierta: abierta,
    fondo: fondo,
    cerrada: cerrada ?? this.cerrada,
    contado: contado ?? this.contado,
    nota: nota ?? this.nota,
  );

  @override
  bool operator ==(Object other) =>
      other is PeriodoBoveda &&
      other.id == id &&
      other.abierta == abierta &&
      other.cerrada == cerrada &&
      other.nota == nota &&
      _mismosMontos(other.fondo, fondo) &&
      _mismosMontos(other.contado, contado);

  @override
  int get hashCode => Object.hash(
    id,
    abierta,
    cerrada,
    nota,
    Object.hashAllUnordered(fondo.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(contado.entries.map((e) => (e.key, e.value))),
  );

  static bool _mismosMontos(Map<MedioPago, int> a, Map<MedioPago, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
