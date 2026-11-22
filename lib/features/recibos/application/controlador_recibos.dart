import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/recibos/domain/almacen_formato_recibo.dart';
import 'package:inventario/features/recibos/domain/armar_recibo.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/impresor_recibos.dart';
import 'package:inventario/features/recibos/domain/resultado_recibo.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';

/// Prints sale receipts in the paper the shop chose.
class ControladorRecibos extends ChangeNotifier {
  ControladorRecibos({
    required this._impresor,
    required this._almacen,
    required this._salidas,
    required this._movimientos,
    this._negocio,
    this._nombreCliente,
  });

  final ImpresorRecibos _impresor;
  final AlmacenFormatoRecibo _almacen;
  final ControladorSalidas _salidas;
  final ControladorMovimientos _movimientos;

  /// Read at print time so a change in Configuración shows at once.
  final DatosNegocio Function()? _negocio;

  /// The name of a credit sale's customer, for its receipt.
  final String? Function(String id)? _nombreCliente;

  FormatoRecibo _formato = FormatoRecibo.termico80;

  FormatoRecibo get formato => _formato;

  Future<void> cargar() async {
    _formato = await _almacen.leer();
    notifyListeners();
  }

  Future<void> cambiarFormato(FormatoRecibo formato) async {
    if (formato == _formato) return;
    _formato = formato;
    notifyListeners();
    await _almacen.guardar(formato);
  }

  /// The receipt of the sale just made; nothing once it was undone.
  Future<ResultadoRecibo> imprimirUltima() {
    final venta = _salidas.ultimaVenta;
    return venta == null
        ? Future.value(const ReciboSinVenta())
        : imprimirVenta(venta.id);
  }

  /// The receipt of any registered sale, by its ticket id.
  Future<ResultadoRecibo> imprimirVenta(String ventaId) async {
    final ventas = await _salidas.ventasRegistradas();
    final venta = ventas[ventaId];
    if (venta == null) return const ReciboSinVenta();
    final recibo = armarRecibo(
      venta: venta,
      lineas: [
        for (final m in _movimientos.todos)
          if (m.ventaId == ventaId) m,
      ],
      todas: ventas.values,
      negocio: _negocio?.call() ?? const DatosNegocio(),
      cliente: _nombreCliente?.call(venta.clienteId ?? '') ?? '',
    );
    if (recibo == null) return const ReciboSinVenta();
    final impreso = await _impresor.imprimir(recibo, _formato);
    return impreso ? const ReciboImpreso() : const ReciboCancelado();
  }
}
