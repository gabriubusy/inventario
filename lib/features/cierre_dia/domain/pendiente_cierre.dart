import 'package:inventario/features/cierre_dia/domain/semaforo.dart';

/// A line of "Para cerrar": what is left (or already settled) before
/// leaving.
class PendienteCierre {
  const PendienteCierre(this.semaforo, this.texto);

  final Semaforo semaforo;
  final String texto;
}
