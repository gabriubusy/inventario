import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/domain/compra.dart';
import 'package:inventario/features/compras/presentation/aviso_compra.dart';

/// "2 pedidos registrados · $ 223,54 · por recibir" with Deshacer for all of
/// them; one order uses the usual notice.
void mostrarPedidosSugeridosRegistrados(
  ScaffoldMessengerState mensajero,
  ControladorCompras compras,
  List<Compra> registradas,
) {
  if (registradas.length == 1) {
    mostrarCompraRegistrada(mensajero, compras, registradas.single);
    return;
  }
  final total = registradas.fold(0, (suma, c) => suma + c.total);
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '${registradas.length} pedidos registrados · '
          '${formatearDolares(total)} · por recibir',
        ),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () =>
              unawaited(_deshacer(mensajero, compras, registradas)),
        ),
      ),
    );
}

Future<void> _deshacer(
  ScaffoldMessengerState mensajero,
  ControladorCompras compras,
  List<Compra> registradas,
) async {
  final todas = await compras.deshacerCompras(registradas);
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          todas
              ? 'Pedidos deshechos'
              : 'Algunos ya recibieron mercancía y se quedaron',
        ),
      ),
    );
}
