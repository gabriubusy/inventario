import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/core/textos_dinero.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';

/// "Nómina registrada · $ 480,00" with Deshacer.
void mostrarRegistroBoveda(
  ScaffoldMessengerState mensajero,
  ControladorBoveda boveda,
  RegistroBoveda registro,
) {
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '${registro.tipo.etiqueta} · '
          '${textoEnMoneda(registro.monto, registro.medio.moneda)} · '
          '${registro.medio.etiqueta}',
        ),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(_deshacer(mensajero, boveda, registro)),
        ),
      ),
    );
}

Future<void> _deshacer(
  ScaffoldMessengerState mensajero,
  ControladorBoveda boveda,
  RegistroBoveda registro,
) async {
  final deshecho = await boveda.deshacerRegistro(registro);
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          deshecho
              ? 'Movimiento deshecho'
              : 'No se pudo deshacer: hubo otro movimiento después',
        ),
      ),
    );
}

/// "Bóveda cerrada" with Deshacer, which opens the period again.
void mostrarBovedaCerrada(
  ScaffoldMessengerState mensajero,
  ControladorBoveda boveda,
) {
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text('Bóveda cerrada'),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(boveda.deshacerCierre()),
        ),
      ),
    );
}
