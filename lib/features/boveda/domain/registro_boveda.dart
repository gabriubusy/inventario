import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';

/// Money put into or taken out of the vault by hand. The amount is always
/// positive, in hundredths of the currency of [medio].
class RegistroBoveda {
  const RegistroBoveda({
    this.id = '',
    required this.fecha,
    required this.tipo,
    required this.medio,
    required this.monto,
    this.nota = '',
  });

  /// Empty until the repository stores it.
  final String id;
  final DateTime fecha;
  final TipoRegistroBoveda tipo;
  final MedioPago medio;
  final int monto;
  final String nota;

  /// The amount with its sign: positive comes in.
  int get conSigno => tipo.signo * monto;

  RegistroBoveda conId(String id) => RegistroBoveda(
    id: id,
    fecha: fecha,
    tipo: tipo,
    medio: medio,
    monto: monto,
    nota: nota,
  );

  @override
  bool operator ==(Object other) =>
      other is RegistroBoveda &&
      other.id == id &&
      other.fecha == fecha &&
      other.tipo == tipo &&
      other.medio == medio &&
      other.monto == monto &&
      other.nota == nota;

  @override
  int get hashCode => Object.hash(id, fecha, tipo, medio, monto, nota);
}
