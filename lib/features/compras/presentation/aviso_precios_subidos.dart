import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/productos/application/cambio_de_precio.dart';

/// A price the order asked to raise (Alt+U on the cost alert).
typedef PrecioPendiente = ({
  String productoId,
  String producto,
  String marca,
  String proveedor,
  int precio,
});

/// Raises the [pendientes] prices once the order is registered, then says so
/// with Deshacer. It queues after the order's own notice.
Future<void> aplicarPreciosSubidos(
  ScaffoldMessengerState mensajero,
  CambiadorDePrecio precios,
  List<PrecioPendiente> pendientes,
) async {
  final cambios = <CambioDePrecio>[];
  for (final p in pendientes) {
    final cambio = await precios.cambiar(
      productoId: p.productoId,
      marca: p.marca,
      proveedor: p.proveedor,
      precio: p.precio,
    );
    if (cambio != null) cambios.add(cambio);
  }
  if (cambios.isEmpty) return;
  final texto = cambios.length == 1
      ? 'Precio de ${pendientes.first.producto} (${pendientes.first.marca}) '
            'subido a ${formatearDolares(pendientes.first.precio)}'
      : 'Precios de ${cambios.length} productos subidos';
  mensajero.showSnackBar(
    SnackBar(
      content: Text(texto),
      persist: false,
      action: SnackBarAction(
        label: 'Deshacer',
        onPressed: () => unawaited(_deshacer(mensajero, precios, cambios)),
      ),
    ),
  );
}

Future<void> _deshacer(
  ScaffoldMessengerState mensajero,
  CambiadorDePrecio precios,
  List<CambioDePrecio> cambios,
) async {
  var todos = true;
  for (final cambio in cambios.reversed) {
    todos = await precios.deshacer(cambio) && todos;
  }
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          todos
              ? 'Precios devueltos a como estaban'
              : 'No se pudo deshacer del todo: algún producto cambió después',
        ),
      ),
    );
}
