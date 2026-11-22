import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/domain/pedido_sugerido.dart';
import 'package:inventario/features/compras/presentation/dialogo_compra.dart';
import 'package:inventario/features/compras/presentation/dialogo_pedido_sugerido.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';

/// F2: with something to restock the order opens already built; with
/// nothing to restock, or an invoice left half typed, the blank one.
Future<void> mostrarPedido(
  BuildContext context, {
  required ControladorCompras compras,
  required ControladorExistencias existencias,
  List<String> proveedores = const [],
  int? Function(int)? aBolivares,
}) async {
  final sugerido = sugerirPedido(existencias.porReponer);
  if (sugerido.grupos.isNotEmpty && compras.borrador == null) {
    final enBlanco = await showDialog<bool>(
      context: context,
      builder: (_) => DialogoPedidoSugerido(
        compras: compras,
        sugerido: sugerido,
        proveedores: proveedores,
      ),
    );
    if (enBlanco != true || !context.mounted) return;
  }
  if (!context.mounted) return;
  await mostrarDialogoCompra(
    context,
    compras: compras,
    existencias: existencias,
    proveedores: proveedores,
    aBolivares: aBolivares,
  );
}
