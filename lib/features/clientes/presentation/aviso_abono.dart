import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';

/// "Abono de $ 4,00 de Abasto · esa factura debe $ 7,90" with Deshacer.
void mostrarAvisoAbono(
  ScaffoldMessengerState mensajero,
  ControladorClientes clientes,
  Cliente cliente,
  AbonoCliente abono, {
  required int debe,
}) {
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'Abono de ${formatearDolares(abono.monto)} de ${cliente.nombre} · '
          '${debe <= 0 ? 'factura pagada' : 'esa factura debe ${formatearDolares(debe)}'}',
        ),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(_deshacer(mensajero, clientes)),
        ),
      ),
    );
}

Future<void> _deshacer(
  ScaffoldMessengerState mensajero,
  ControladorClientes clientes,
) async {
  if (await clientes.deshacerAbono()) return;
  mensajero.showSnackBar(
    const SnackBar(
      content: Text('No se pudo deshacer: el cliente tuvo otro movimiento'),
    ),
  );
}
