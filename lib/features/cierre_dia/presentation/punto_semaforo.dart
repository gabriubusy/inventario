import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';
import 'package:inventario/features/cierre_dia/presentation/estilo_semaforo.dart';

/// The round light of a line; the words beside it say the same.
class PuntoSemaforo extends StatelessWidget {
  const PuntoSemaforo(this.semaforo, {super.key});

  static const _diametro = 12.0;

  final Semaforo semaforo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: semaforo.punto(context.coloresEstado),
      ),
      child: const SizedBox.square(dimension: _diametro),
    );
  }
}
