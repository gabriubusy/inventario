import 'package:flutter/material.dart';
import 'package:inventario/features/recibos/domain/resultado_recibo.dart';

/// Tells how printing a receipt ended.
void avisarRecibo(ScaffoldMessengerState mensajero, ResultadoRecibo resultado) {
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(switch (resultado) {
          ReciboImpreso() => 'Recibo guardado o impreso',
          ReciboCancelado() => 'El recibo no se imprimió ni se guardó',
          ReciboSinVenta() => 'No hay una venta de la que sacar el recibo',
        }),
      ),
    );
}
