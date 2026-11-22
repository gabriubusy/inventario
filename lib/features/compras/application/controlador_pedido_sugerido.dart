import 'package:flutter/foundation.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/domain/compra.dart';
import 'package:inventario/features/compras/domain/grupo_sugerido.dart';
import 'package:inventario/features/compras/domain/linea_sugerida.dart';
import 'package:inventario/features/compras/domain/pedido_sugerido.dart';
import 'package:inventario/features/compras/domain/resultados_compra.dart';
import 'package:inventario/features/compras/domain/resultados_pedido_sugerido.dart';

/// The restock order being reviewed: one editable group per supplier that
/// registers as one order each, all with the same way of paying.
class ControladorPedidoSugerido extends ChangeNotifier {
  ControladorPedidoSugerido(this._compras, PedidoSugerido sugerido)
    : _grupos = sugerido.grupos,
      sinMarca = [for (final p in sugerido.sinMarca) p.nombre];

  final ControladorCompras _compras;
  List<GrupoSugerido> _grupos;

  /// Names of the low products that have no brand to order from.
  final List<String> sinMarca;

  List<GrupoSugerido> get grupos => _grupos;

  /// Orders that registering now would make.
  int get pedidosPorHacer =>
      _grupos.where((g) => g.incluidas.isNotEmpty).length;

  int get total => _grupos.fold(0, (suma, g) => suma + g.subtotal);

  /// When the supplier was last ordered from, to compare prices by eye.
  DateTime? ultimoPedidoA(String proveedor) =>
      proveedor.trim().isEmpty ? null : _compras.ultimoPedidoA(proveedor);

  void ponerProveedor(String clave, String proveedor) =>
      _cambiarGrupo(clave, (g) => g.copyWith(proveedor: proveedor));

  void ponerFactura(String clave, String factura) =>
      _cambiarGrupo(clave, (g) => g.copyWith(factura: factura));

  /// Changes one line of a group; [cambio] receives it and returns the new one.
  void editarLinea(
    String clave,
    int indice,
    LineaSugerida Function(LineaSugerida) cambio,
  ) => _cambiarGrupo(
    clave,
    (g) => g.copyWith(
      lineas: [
        for (final (i, l) in g.lineas.indexed) i == indice ? cambio(l) : l,
      ],
    ),
  );

  void _cambiarGrupo(String clave, GrupoSugerido Function(GrupoSugerido) f) {
    _grupos = [for (final g in _grupos) g.clave == clave ? f(g) : g];
    notifyListeners();
  }

  /// Registers one order per supplier with lines ticked. All or nothing as far
  /// as validation goes; an order that fails later leaves the earlier ones in.
  Future<ResultadoPedidoSugerido> registrar({
    required bool credito,
    required int? dias,
    required MedioPago medio,
  }) async {
    final porHacer = [
      for (final g in _grupos)
        if (g.incluidas.isNotEmpty) g,
    ];
    if (porHacer.isEmpty) return const PedidoSinLineas();
    for (final g in porHacer) {
      if (g.sinProveedor) {
        return const PedidoIncompleto(
          'Elige el proveedor de los productos sin proveedor',
        );
      }
      for (final l in g.incluidas) {
        if (!l.completa) {
          return PedidoIncompleto(
            '${l.producto.nombre}: falta la cantidad o el costo '
            '(o quítalo del pedido)',
          );
        }
      }
    }
    if (credito && (dias == null || dias <= 0)) {
      return const PedidoIncompleto('Escribe en cuántos días vence');
    }
    if (!credito &&
        medio.moneda == Moneda.bolivares &&
        _compras.tasaDeHoy == null) {
      return const PedidoSinTasa();
    }
    final hoy = _compras.hoy;
    final hechas = <Compra>[];
    for (final g in porHacer) {
      final resultado = await _compras.registrar(
        Compra(
          fecha: hoy,
          proveedor: g.proveedor.trim(),
          factura: g.factura.trim(),
          lineas: [for (final l in g.incluidas) l.aLineaCompra()],
          vence: credito
              ? DateTime(hoy.year, hoy.month, hoy.day + dias!)
              : null,
          medio: credito ? null : medio,
        ),
      );
      switch (resultado) {
        case CompraRegistrada(:final compra):
          hechas.add(compra);
          _grupos = [
            for (final otro in _grupos)
              if (otro.clave != g.clave) otro,
          ];
        case CompraSinProducto(:final producto):
          return _fallo(hechas, '$producto ya no existe; quítalo del pedido');
        case CompraSinTasa():
          return _fallo(hechas, 'Falta la tasa de hoy para pagar en bolívares');
      }
    }
    notifyListeners();
    return PedidosRegistrados(hechas);
  }

  ResultadoPedidoSugerido _fallo(List<Compra> hechas, String motivo) {
    notifyListeners();
    return hechas.isEmpty
        ? PedidoIncompleto(motivo)
        : PedidosParciales(hechas, motivo);
  }
}
