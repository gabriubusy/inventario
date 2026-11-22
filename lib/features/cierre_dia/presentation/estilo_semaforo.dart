import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';

/// The colours of each light, taken from the stock alerts so the app keeps
/// one green, one amber and one red.
extension EstiloSemaforo on Semaforo {
  Color punto(ColoresEstado colores) => switch (this) {
    Semaforo.verde => colores.textoBien,
    Semaforo.ambar => colores.barraBajo,
    Semaforo.rojo => colores.barraAgotado,
  };

  Color texto(ColoresEstado colores) => switch (this) {
    Semaforo.verde => colores.textoBien,
    Semaforo.ambar => colores.textoBajo,
    Semaforo.rojo => colores.textoAgotado,
  };
}
