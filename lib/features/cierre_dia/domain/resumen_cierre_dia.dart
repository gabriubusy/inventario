import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/conteo_de_dinero.dart';
import 'package:inventario/features/cierre_dia/domain/datos_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/filas_de_dinero.dart';
import 'package:inventario/features/cierre_dia/domain/filas_del_negocio.dart';
import 'package:inventario/features/cierre_dia/domain/filas_pendientes.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/pendiente_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';
import 'package:inventario/features/cierre_dia/domain/textos_cierre.dart';

/// "Cómo terminó el día": the list of lines with their lights and what is
/// left in "Para cerrar". See `CriteriosCierre` for what each light means.
class ResumenCierreDia {
  const ResumenCierreDia({
    required this.filas,
    required this.paraCerrar,
    required this.cajaPorCerrar,
  });

  factory ResumenCierreDia.de(DatosCierreDia datos) => ResumenCierreDia(
    filas: [
      ...filasDeDinero(datos),
      ...filasDelNegocio(datos),
      ...filasPendientes(datos),
    ],
    paraCerrar: _paraCerrar(datos),
    cajaPorCerrar: datos.caja is PeriodoPorContar,
  );

  final List<FilaCierre> filas;
  final List<PendienteCierre> paraCerrar;

  /// "Cerrar el día" has a till to count.
  final bool cajaPorCerrar;

  /// The worst light of the whole day.
  Semaforo get general =>
      filas.fold(Semaforo.verde, (peor, f) => peor.peor(f.semaforo));

  List<FilaCierre> delGrupo(GrupoCierre grupo) => [
    for (final f in filas)
      if (f.grupo == grupo) f,
  ];

  /// Lines that offer an action, numbered Alt+1... in this order.
  List<FilaCierre> get conAccion => [
    for (final f in filas)
      if (f.accion != null) f,
  ];

  bool get hayBovedaPorContar =>
      filas.any((f) => f.accion == AccionCierre.abrirBoveda);

  /// The money first, then orders waiting and the backup when they are
  /// still to do; everything else is only a notice.
  static List<PendienteCierre> _paraCerrar(DatosCierreDia datos) => [
    ..._dinero(datos),
    for (final f in filasPendientes(datos))
      if (f.accion == AccionCierre.verPedidos ||
          f.accion == AccionCierre.respaldar)
        PendienteCierre(f.semaforo, _textoPendiente(f)),
  ];

  static List<PendienteCierre> _dinero(DatosCierreDia datos) => [
    switch (datos.caja) {
      SinPeriodoHoy() when datos.tickets > 0 => const PendienteCierre(
        Semaforo.ambar,
        'Hubo ventas sin abrir la caja',
      ),
      SinPeriodoHoy() => const PendienteCierre(
        Semaforo.verde,
        'La caja no se abrió hoy',
      ),
      PeriodoPorContar() => const PendienteCierre(
        Semaforo.ambar,
        'Falta contar la caja',
      ),
      PeriodoContado(:final diferencias) when diferencias.isNotEmpty =>
        PendienteCierre(
          Semaforo.rojo,
          'La caja cerró con diferencia · ${textoDiferencias(diferencias)}',
        ),
      PeriodoContado() => const PendienteCierre(Semaforo.verde, 'Caja cuadra'),
    },
    if (datos.boveda case final boveda?)
      switch (boveda) {
        SinPeriodoHoy() => const PendienteCierre(
          Semaforo.verde,
          'La bóveda no tiene periodo abierto',
        ),
        PeriodoPorContar() => const PendienteCierre(
          Semaforo.ambar,
          'Falta contar la bóveda',
        ),
        PeriodoContado(:final diferencias) when diferencias.isNotEmpty =>
          PendienteCierre(
            Semaforo.rojo,
            'La bóveda cerró con diferencia · '
            '${textoDiferencias(diferencias)}',
          ),
        PeriodoContado() => const PendienteCierre(
          Semaforo.verde,
          'Bóveda cuadra',
        ),
      },
  ];

  static String _textoPendiente(FilaCierre fila) => switch (fila.accion) {
    AccionCierre.verPedidos => '${fila.estado} por recibir',
    AccionCierre.respaldar => 'Falta respaldar · ${fila.estado.toLowerCase()}',
    _ => fila.titulo,
  };
}
