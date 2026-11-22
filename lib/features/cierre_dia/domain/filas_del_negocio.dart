import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/unidad.dart';
import 'package:inventario/features/cierre_dia/domain/datos_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';
import 'package:inventario/features/cierre_dia/domain/textos_cierre.dart';

/// Sold, profit and spending of the day.
List<FilaCierre> filasDelNegocio(DatosCierreDia datos) => [
  _vendido(datos),
  _ganancia(datos),
  _gastos(datos),
];

/// Sales minus cost minus spending, in dollar hundredths.
int gananciaDelDia(DatosCierreDia datos) =>
    datos.vendido - datos.costoVendido - datos.gastos;

FilaCierre _vendido(DatosCierreDia datos) {
  final bolivares = datos.vendidoBolivares;
  final sinVentas = datos.tickets == 0;
  return FilaCierre(
    grupo: GrupoCierre.negocio,
    titulo: 'Vendido',
    detalle: [
      cuantos(datos.tickets, 'ticket', 'tickets'),
      UnidadBase.kg.formatear(datos.gramos),
      ?(bolivares == null ? null : formatearBolivares(bolivares)),
    ].join(' · '),
    semaforo: sinVentas ? Semaforo.ambar : Semaforo.verde,
    estado: sinVentas ? 'Sin ventas' : '',
    valor: formatearDolares(datos.vendido),
  );
}

FilaCierre _ganancia(DatosCierreDia datos) {
  final ganancia = gananciaDelDia(datos);
  final sinCosto = datos.ventasSinCosto;
  final (semaforo, estado) = ganancia < 0
      ? (Semaforo.rojo, 'Pérdida')
      : sinCosto > 0
      ? (Semaforo.ambar, 'Incompleta')
      : (Semaforo.verde, '');
  return FilaCierre(
    grupo: GrupoCierre.negocio,
    titulo: 'Ganancia estimada',
    detalle: sinCosto > 0
        ? 'ventas − costo − gastos · '
              '${cuantos(sinCosto, 'venta', 'ventas')} sin costo'
        : 'ventas − costo − gastos',
    semaforo: semaforo,
    estado: estado,
    valor: formatearDolares(ganancia),
  );
}

FilaCierre _gastos(DatosCierreDia datos) {
  if (datos.cuantosGastos == 0) {
    return FilaCierre(
      grupo: GrupoCierre.negocio,
      titulo: 'Gastos y nómina',
      detalle: 'Hoy no hubo gastos',
      semaforo: Semaforo.verde,
      estado: '',
      valor: formatearDolares(0),
    );
  }
  final masQueVendido = datos.gastos > datos.vendido;
  return FilaCierre(
    grupo: GrupoCierre.negocio,
    titulo: 'Gastos y nómina',
    detalle: [
      cuantos(datos.cuantosGastos, 'gasto', 'gastos'),
      if (datos.nomina > 0) 'nómina ${formatearDolares(datos.nomina)}',
    ].join(' · '),
    semaforo: masQueVendido ? Semaforo.ambar : Semaforo.verde,
    estado: masQueVendido ? 'Más que lo vendido' : '',
    valor: formatearDolares(datos.gastos),
  );
}
