import 'package:flutter/foundation.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/cierre_dia/domain/conteo_de_dinero.dart';
import 'package:inventario/features/cierre_dia/domain/criterios_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/datos_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/resumen_cierre_dia.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/gastos/domain/categoria_gasto.dart';
import 'package:inventario/features/incidencias/application/controlador_incidencias.dart';
import 'package:inventario/features/incidencias/domain/incidencia.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/domain/estado_stock.dart';
import 'package:inventario/features/respaldo/application/controlador_respaldo.dart';
import 'package:inventario/features/vencimientos/domain/por_vencer.dart';

/// Gathers what the other controllers already know into the end-of-day
/// summary. It is worked out once per change, never on every repaint.
class ControladorCierreDia extends ChangeNotifier {
  ControladorCierreDia({
    required this.caja,
    required this.movimientos,
    required this.compras,
    required this.gastos,
    required this.existencias,
    required this.aBolivares,
    this.boveda,
    this.incidencias,
    this.respaldo,
  }) {
    for (final fuente in _fuentes) {
      fuente.addListener(_alCambiar);
    }
  }

  final ControladorCaja caja;
  final ControladorMovimientos movimientos;
  final ControladorCompras compras;
  final ControladorGastos gastos;
  final ControladorExistencias existencias;
  final int? Function(int) aBolivares;
  final ControladorBoveda? boveda;
  final ControladorIncidencias? incidencias;
  final ControladorRespaldo? respaldo;

  ResumenCierreDia? _resumen;

  List<Listenable> get _fuentes => [
    caja,
    movimientos,
    compras,
    gastos,
    existencias,
    ?boveda,
    ?incidencias,
    ?respaldo,
  ];

  @override
  void dispose() {
    for (final fuente in _fuentes) {
      fuente.removeListener(_alCambiar);
    }
    super.dispose();
  }

  void _alCambiar() {
    _resumen = null;
    notifyListeners();
  }

  ResumenCierreDia get resumen => _resumen ??= ResumenCierreDia.de(_datos());

  /// Reads again what lives in the repositories, as their own screens do.
  Future<void> cargar() async {
    await caja.cargar();
    await boveda?.cargar();
  }

  DatosCierreDia _datos() {
    final hoy = movimientos.hoy;
    final lineas = movimientos.todos.where((m) => diasEntre(m.fecha, hoy) == 0);
    final ventas = [
      for (final m in lineas)
        if (m.tipo == TipoMovimiento.venta && !m.anulada) m,
    ];
    final devueltas = [
      for (final m in lineas)
        if (m.tipo == TipoMovimiento.devolucionCliente) m,
    ];
    final resumenDia = movimientos.resumenDeHoy;
    final gastosDeHoy = [
      for (final g in gastos.todos)
        if (!g.esIngreso && diasEntre(g.fecha, hoy) == 0) g,
    ];
    final pedidos = compras.resumenPedidos;
    final cuentas = compras.resumen;
    final vencimientos = contarVencimientos(existencias.porVencer(hoy));
    final reponer = existencias.porReponer;
    final agotados = reponer.where((p) => p.estado == EstadoStock.agotado);
    final abiertas = [
      for (final i in incidencias?.todas ?? const <Incidencia>[])
        if (i.abierta) i,
    ];
    final masViejo = pedidos.masViejo;
    return DatosCierreDia(
      caja: _conteoDeCaja(hoy),
      boveda: _conteoDeBoveda(hoy),
      tickets: resumenDia.ventas,
      vendido: resumenDia.vendido,
      vendidoBolivares: aBolivares(resumenDia.vendido),
      gramos: resumenDia.gramos,
      costoVendido:
          ventas.fold(0, (t, m) => t + (m.costo ?? 0)) -
          devueltas.fold(0, (t, m) => t + (m.costo ?? 0)),
      ventasSinCosto: ventas.where((m) => m.costo == null).length,
      gastos: gastosDeHoy.fold(0, (t, g) => t + (g.enDolares ?? 0)),
      cuantosGastos: gastosDeHoy.length,
      nomina: gastosDeHoy
          .where((g) => g.categoria == CategoriaGasto.sueldos)
          .fold(0, (t, g) => t + (g.enDolares ?? 0)),
      pedidosPendientes: pedidos.pendientes,
      porRecibir: pedidos.porRecibir,
      diasPedidoMasViejo: masViejo == null ? 0 : diasEntre(masViejo, hoy),
      cuentasVencidas: cuentas.vencidas,
      deudaVencida: cuentas.vencido,
      cuentasPorVencer: cuentas.porVencerCuantas,
      lotesRojos: vencimientos.rojos,
      lotesAmbar: vencimientos.ambar,
      agotados: agotados.length,
      bajos: reponer.length - agotados.length,
      incidenciasAbiertas: abiertas.length,
      incidenciasViejas: abiertas
          .where(
            (i) => diasEntre(i.fecha, hoy) > CriteriosCierre.diasIncidenciaRojo,
          )
          .length,
      respaldoDisponible: respaldo?.disponible ?? false,
      diasSinRespaldo: respaldo?.diasSinRespaldo,
    );
  }

  ConteoDeDinero _conteoDeCaja(DateTime hoy) {
    if (caja.abierta case final abierta?) {
      return PeriodoPorContar(
        debe: totalEnDolares(caja.saldosDe(abierta), caja.tasaDeHoy),
      );
    }
    final ultima = caja.ultimaCerrada;
    final cerrada = ultima?.cerrada;
    if (ultima == null || cerrada == null || diasEntre(cerrada, hoy) != 0) {
      return const SinPeriodoHoy();
    }
    return PeriodoContado(
      diferencias: diferenciasDeConteo(caja.saldosDe(ultima), ultima.contado),
    );
  }

  ConteoDeDinero? _conteoDeBoveda(DateTime hoy) {
    final boveda = this.boveda;
    if (boveda == null) return null;
    if (boveda.abierto case final abierto?) {
      return PeriodoPorContar(
        debe: totalEnDolares(boveda.saldosDe(abierto), boveda.tasaDeHoy),
      );
    }
    final ultimo = boveda.ultimoCerrado;
    final cerrado = ultimo?.cerrada;
    if (ultimo == null || cerrado == null || diasEntre(cerrado, hoy) != 0) {
      return const SinPeriodoHoy();
    }
    return PeriodoContado(
      diferencias: diferenciasDeConteo(boveda.saldosDe(ultimo), ultimo.contado),
    );
  }
}
