import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/conteo_de_dinero.dart';
import 'package:inventario/features/cierre_dia/domain/datos_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';
import 'package:inventario/features/cierre_dia/domain/textos_cierre.dart';

/// The till and, when there is one, the vault.
List<FilaCierre> filasDeDinero(DatosCierreDia datos) => [
  _caja(datos),
  if (datos.boveda case final boveda?) _boveda(boveda),
];

FilaCierre _caja(DatosCierreDia datos) {
  const titulo = 'Caja · ventas';
  return switch (datos.caja) {
    SinPeriodoHoy() when datos.tickets > 0 => const FilaCierre(
      grupo: GrupoCierre.dinero,
      titulo: titulo,
      detalle: 'Hubo ventas y la caja no se abrió',
      semaforo: Semaforo.ambar,
      estado: 'Sin abrir',
    ),
    SinPeriodoHoy() => const FilaCierre(
      grupo: GrupoCierre.dinero,
      titulo: titulo,
      detalle: 'Hoy no se abrió',
      semaforo: Semaforo.verde,
      estado: 'Sin movimiento',
    ),
    PeriodoPorContar(:final debe) => FilaCierre(
      grupo: GrupoCierre.dinero,
      titulo: titulo,
      detalle: 'Debería haber ${formatearDolares(debe)} · falta contarla',
      semaforo: Semaforo.ambar,
      estado: 'Sin cerrar',
      accion: AccionCierre.contarCaja,
    ),
    PeriodoContado(:final diferencias) => _contado(
      titulo,
      diferencias,
      AccionCierre.verCaja,
    ),
  };
}

FilaCierre _boveda(ConteoDeDinero boveda) {
  const titulo = 'Bóveda · el resto del dinero';
  return switch (boveda) {
    SinPeriodoHoy() => const FilaCierre(
      grupo: GrupoCierre.dinero,
      titulo: titulo,
      detalle: 'No hay un periodo abierto',
      semaforo: Semaforo.verde,
      estado: 'Sin periodo',
    ),
    PeriodoPorContar(:final debe) => FilaCierre(
      grupo: GrupoCierre.dinero,
      titulo: titulo,
      detalle: 'Debería haber ${formatearDolares(debe)} · falta contarla',
      semaforo: Semaforo.ambar,
      estado: 'Sin cerrar',
      accion: AccionCierre.abrirBoveda,
    ),
    PeriodoContado(:final diferencias) => _contado(
      titulo,
      diferencias,
      AccionCierre.abrirBoveda,
    ),
  };
}

/// A difference says how much and where, and offers the screen where the
/// movements behind it can be looked into.
FilaCierre _contado(
  String titulo,
  Map<MedioPago, int> diferencias,
  AccionCierre accion,
) => diferencias.isEmpty
    ? FilaCierre(
        grupo: GrupoCierre.dinero,
        titulo: titulo,
        detalle: 'Contada y cuadrada',
        semaforo: Semaforo.verde,
        estado: 'Cuadra',
      )
    : FilaCierre(
        grupo: GrupoCierre.dinero,
        titulo: titulo,
        detalle: textoDiferencias(diferencias),
        semaforo: Semaforo.rojo,
        estado: 'Diferencia',
        accion: accion,
      );
