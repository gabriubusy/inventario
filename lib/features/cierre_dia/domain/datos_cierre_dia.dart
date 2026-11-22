import 'package:inventario/features/cierre_dia/domain/conteo_de_dinero.dart';

/// Everything the end-of-day summary needs, already worked out by the
/// controllers, so the summary itself walks no history.
class DatosCierreDia {
  const DatosCierreDia({
    this.caja = const SinPeriodoHoy(),
    this.boveda,
    this.tickets = 0,
    this.vendido = 0,
    this.vendidoBolivares,
    this.gramos = 0,
    this.costoVendido = 0,
    this.ventasSinCosto = 0,
    this.gastos = 0,
    this.cuantosGastos = 0,
    this.nomina = 0,
    this.pedidosPendientes = 0,
    this.porRecibir = 0,
    this.diasPedidoMasViejo = 0,
    this.cuentasVencidas = 0,
    this.deudaVencida = 0,
    this.cuentasPorVencer = 0,
    this.lotesRojos = 0,
    this.lotesAmbar = 0,
    this.agotados = 0,
    this.bajos = 0,
    this.incidenciasAbiertas = 0,
    this.incidenciasViejas = 0,
    this.respaldoDisponible = false,
    this.diasSinRespaldo,
  });

  final ConteoDeDinero caja;

  /// Null when the app has no vault.
  final ConteoDeDinero? boveda;

  /// Tickets, not lines, today.
  final int tickets;

  /// Dollar hundredths sold today, minus customer refunds.
  final int vendido;
  final int? vendidoBolivares;

  /// Weight sold, scaled like `UnidadBase.kg`.
  final int gramos;

  /// Cost of what was sold, and sales that carry none.
  final int costoVendido;
  final int ventasSinCosto;

  /// Money spent today (never incomes), how many, and the payroll part.
  final int gastos;
  final int cuantosGastos;
  final int nomina;

  final int pedidosPendientes;
  final int porRecibir;
  final int diasPedidoMasViejo;

  final int cuentasVencidas;
  final int deudaVencida;
  final int cuentasPorVencer;

  /// Lots expired or within 3 days, and within the week.
  final int lotesRojos;
  final int lotesAmbar;

  final int agotados;
  final int bajos;

  final int incidenciasAbiertas;
  final int incidenciasViejas;

  /// False when backups do not exist here (web); the line is left out.
  final bool respaldoDisponible;

  /// Null when there was never a backup.
  final int? diasSinRespaldo;
}
