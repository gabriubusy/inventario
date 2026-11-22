import 'package:flutter/foundation.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/transacciones.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/domain/datos_producto.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/productos/domain/resultado_guardar_producto.dart';
import 'package:inventario/features/salidas/domain/credito_venta.dart';
import 'package:inventario/features/salidas/domain/devolucion_cliente.dart';
import 'package:inventario/features/salidas/domain/devolver_venta.dart';
import 'package:inventario/features/salidas/domain/mas_vendidos.dart';
import 'package:inventario/features/salidas/domain/modo_venta.dart';
import 'package:inventario/features/salidas/domain/movimiento_de_venta.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/repositorio_ventas.dart';
import 'package:inventario/features/salidas/domain/resultado_anulacion.dart';
import 'package:inventario/features/salidas/domain/resultado_cobro.dart';
import 'package:inventario/features/salidas/domain/resultado_salida.dart';
import 'package:inventario/features/salidas/domain/resumen_cobro.dart';
import 'package:inventario/features/salidas/domain/salida.dart';
import 'package:inventario/features/salidas/domain/ticket.dart';
import 'package:inventario/features/salidas/domain/vender.dart';
import 'package:inventario/features/salidas/domain/vender_ticket.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

typedef _UltimaVenta = ({
  List<CambioProducto> cambios,
  List<Movimiento> anotados,
  Venta? venta,
});

/// Takes sold goods out of the stock and remembers the last sale so it can
/// be undone. Also remembers how each product was last sold, to offer it.
class ControladorSalidas extends ChangeNotifier {
  ControladorSalidas(
    this._existencias, {
    this._movimientos,
    this._ventas,
    this._tasaDeHoy,
    this._clientes,
    this._transacciones = const SinTransaccion(),
  });

  final ControladorExistencias _existencias;

  /// Stock and history change together or not at all.
  final Transacciones _transacciones;

  /// Where each sale is noted for the day's history; optional in tests.
  final ControladorMovimientos? _movimientos;

  /// Where paid tickets and their payments are kept; optional in tests.
  final RepositorioVentas? _ventas;

  /// Who owes the unpaid part of a credit sale; credit needs it.
  final ControladorClientes? _clientes;

  /// Today's Bs per dollar, null while missing; each sale keeps the one it
  /// used. Without it (tests) sales go through with no rate.
  final int? Function()? _tasaDeHoy;
  final _ultimoModo = <String, ModoVenta>{};
  _UltimaVenta? _ultima;

  /// Only while the sale is still the latest movement: after a purchase or a
  /// loss, Ctrl+Z must not reach back to an older sale.
  bool get puedeDeshacer {
    final ultima = _ultima;
    if (ultima == null) return false;
    return _movimientos?.sonLosUltimos(ultima.anotados) ?? true;
  }

  /// The sale just made, for its receipt; null once it is undone.
  Venta? get ultimaVenta => _ultima?.venta;

  /// The ticket being rung up; kept when its window closes, so Esc never
  /// loses it. Emptied once it is paid.
  Ticket ticketEnCurso = const Ticket();

  /// Offered first in the next payment.
  MedioPago ultimoMedio = MedioPago.efectivoDolares;

  int? get tasaDeHoy => _tasaDeHoy?.call();

  /// Paid tickets by id, to show how each sale was paid.
  Future<Map<String, Venta>> ventasRegistradas() async => {
    for (final venta in await _ventas?.obtenerTodas() ?? const <Venta>[])
      venta.id: venta,
  };

  /// The quick buttons of the sale window: the most sold products that
  /// still exist, best first.
  List<Producto> masVendidosAhora({int cuantos = 8}) {
    final movimientos = _movimientos;
    if (movimientos == null) return const [];
    return [
      for (final id in masVendidos(
        movimientos.todos,
        movimientos.hoy,
        cuantos: cuantos,
      ))
        ?_buscar(id),
    ];
  }

  /// Whole piece unless this product was last sold by weight.
  ModoVenta modoPara(String productoId) =>
      _ultimoModo[productoId] ?? ModoVenta.piezaEntera;

  Future<ResultadoSalida> registrar(String productoId, Salida salida) async {
    final tasa = _tasaDeHoy?.call();
    if (_tasaDeHoy != null && tasa == null) return const SinTasaDelDia();
    final antes = _buscar(productoId);
    if (antes == null) return const SalidaSinProducto();
    final despues = vender(antes, salida);
    if (despues == null) return const SinExistencias();
    return _transacciones.enUna(() async {
      final resultado = await _existencias.actualizarProducto(
        productoId,
        DatosProducto.desde(despues),
      );
      switch (resultado) {
        case ProductoGuardado(:final producto):
          final anotado = await _movimientos?.anotar(
            _movimientoDe(antes, salida, tasa),
          );
          _recordarModo(productoId, salida);
          _ultima = (
            cambios: [(antes: antes, despues: producto)],
            anotados: [?anotado],
            venta: null,
          );
          notifyListeners();
          return SalidaRegistrada(producto);
        // The name is unchanged, so it cannot clash with another product.
        case NombreRepetido():
          return const SalidaSinProducto();
      }
    });
  }

  /// Sells every line of [ticket] and keeps how it was paid, all at once.
  Future<ResultadoCobro> cobrar(
    Ticket ticket,
    List<PagoVenta> pagos, {
    CreditoVenta? credito,
  }) async {
    final tasa = _tasaDeHoy?.call();
    final enBolivares = pagos.any((p) => p.medio.moneda == Moneda.bolivares);
    if ((_tasaDeHoy != null || enBolivares) && tasa == null) {
      return const CobroSinTasa();
    }
    final cobro = ResumenCobro(
      total: ticket.total,
      pagos: pagos,
      tasa: tasa ?? 0,
    );
    // On credit the unpaid part is the debt, so something must be left.
    final alcanza = credito == null
        ? cobro.puedeRegistrarse
        : cobro.falta > 0 &&
              !cobro.vueltoSinEfectivo &&
              _clientes?.buscar(credito.clienteId) != null;
    if (ticket.vacio || !alcanza) return const CobroIncompleto();
    final (:cambios, :sinExistencias) = venderTicket(ticket, _buscar);
    if (sinExistencias != null) return CobroSinExistencias(sinExistencias);
    final hecho = await _transacciones.enUna(() async {
      final datos = Venta(
        fecha: DateTime.now(),
        total: ticket.total,
        tasa: tasa,
        pagos: pagos,
        lista: ticket.lista,
        clienteId: credito?.clienteId,
        vence: credito?.vence,
        credito: credito == null ? 0 : cobro.falta,
      );
      final venta = await _ventas?.registrar(datos) ?? datos;
      for (final cambio in cambios) {
        await _existencias.actualizarProducto(
          cambio.antes.id,
          DatosProducto.desde(cambio.despues),
        );
      }
      final anotados = await _anotarLineas(ticket, cambios, tasa, venta.id);
      return (venta: venta, anotados: anotados);
    });
    for (final linea in ticket.lineas) {
      _recordarModo(linea.productoId, linea.salida);
    }
    ticketEnCurso = const Ticket();
    if (pagos.isNotEmpty) ultimoMedio = pagos.last.medio;
    _clientes?.ventaRegistrada(hecho.venta);
    _ultima = (
      cambios: [
        for (final c in cambios)
          (antes: c.antes, despues: _buscar(c.antes.id)!),
      ],
      anotados: hecho.anotados,
      venta: hecho.venta,
    );
    notifyListeners();
    return VentaCobrada(hecho.venta);
  }

  /// Puts the products back as they were before the last sale. Refused
  /// (false) when something else changed one of them since, to not lose it.
  Future<bool> deshacer() async {
    final ultima = _ultima;
    if (ultima == null || !puedeDeshacer) return false;
    _ultima = null;
    notifyListeners();
    if (ultima.cambios.any((c) => _buscar(c.despues.id) != c.despues)) {
      return false;
    }
    // A return already hangs from it: undoing would leave it orphaned.
    final historial = _movimientos?.todos ?? const <Movimiento>[];
    if (ultima.anotados.any((m) => yaDevuelto(m, historial) > 0)) return false;
    // A customer already paid on this credit sale: it can't vanish.
    if (ultima.venta case final venta?
        when (_clientes?.abonosDeVenta(venta.id).isNotEmpty ?? false)) {
      return false;
    }
    return _transacciones.enUna(() async {
      var bien = true;
      for (final cambio in ultima.cambios) {
        final resultado = await _existencias.actualizarProducto(
          cambio.antes.id,
          DatosProducto.desde(cambio.antes),
        );
        bien = bien && resultado is ProductoGuardado;
      }
      for (final anotado in ultima.anotados) {
        await _movimientos?.quitar(anotado);
      }
      if (ultima.venta case final venta? when venta.id.isNotEmpty) {
        await _ventas?.quitar(venta.id);
        _clientes?.ventaQuitada(venta.id);
      }
      return bien;
    });
  }

  /// Gives a sale's goods back to its brand lot and keeps the sale in the
  /// day's list, crossed out. Unlike undo, it works on any sale of the day.
  Future<ResultadoAnulacion> anular(Movimiento venta) async {
    if (venta.anulada) return const YaAnulada();
    if (yaDevuelto(venta, _movimientos?.todos ?? const []) > 0) {
      return const AnulacionConDevolucion();
    }
    if (_clientes case final clientes?
        when venta.ventaId != null &&
            clientes.abonosDeVenta(venta.ventaId!).isNotEmpty) {
      return const AnulacionConAbonos();
    }
    final producto = _buscar(venta.productoId);
    if (producto == null) return const AnulacionSinProducto();
    final devuelto = devolverVenta(
      producto,
      marca: venta.marca,
      proveedor: venta.proveedor,
      piezas: venta.piezas,
      cantidad: venta.cantidad,
      abrioPieza: venta.abrioPieza,
    );
    await _transacciones.enUna(() async {
      await _existencias.actualizarProducto(
        producto.id,
        DatosProducto.desde(devuelto),
      );
      await _movimientos?.anular(venta.id);
    });
    // That sale can no longer be undone on top of the cancellation.
    if (_ultima?.anotados.any((m) => m.id == venta.id) ?? false) {
      _ultima = null;
    }
    notifyListeners();
    return const VentaAnulada();
  }

  /// One movement per line, each priced against its lot as it was right
  /// before that line (two lines can share a lot).
  Future<List<Movimiento>> _anotarLineas(
    Ticket ticket,
    List<CambioProducto> cambios,
    int? tasa,
    String ventaId,
  ) async {
    final estado = {for (final c in cambios) c.antes.id: c.antes};
    final anotados = <Movimiento>[];
    for (final linea in ticket.lineas) {
      final antes = estado[linea.productoId]!;
      final anotado = await _movimientos?.anotar(
        _movimientoDe(
          antes,
          linea.salida,
          tasa,
          ventaId: ventaId.isEmpty ? null : ventaId,
          cobrado: (importe: linea.importe),
        ),
      );
      if (anotado != null) anotados.add(anotado);
      estado[linea.productoId] = vender(antes, linea.salida)!;
    }
    return anotados;
  }

  Movimiento _movimientoDe(
    Producto antes,
    Salida salida,
    int? tasa, {
    String? ventaId,
    ({int? importe})? cobrado,
  }) => movimientoDeVenta(
    antes,
    salida,
    fecha: DateTime.now(),
    tasa: tasa,
    ventaId: ventaId,
    cobrado: cobrado,
  );

  void _recordarModo(String productoId, Salida salida) {
    if (salida.modo case final modo?) _ultimoModo[productoId] = modo;
  }

  Producto? _buscar(String id) {
    for (final producto in _existencias.productos) {
      if (producto.id == id) return producto;
    }
    return null;
  }
}
