import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';

/// One line of the end-of-day list, with its text already formatted.
class FilaCierre {
  const FilaCierre({
    required this.grupo,
    required this.titulo,
    required this.detalle,
    required this.semaforo,
    required this.estado,
    this.valor,
    this.accion,
  });

  final GrupoCierre grupo;
  final String titulo;
  final String detalle;
  final Semaforo semaforo;

  /// The word that goes with the light: "Sin cerrar", "Cuadra".
  final String estado;

  /// A figure shown on the right instead of the state ("$ 612,40").
  final String? valor;
  final AccionCierre? accion;
}
