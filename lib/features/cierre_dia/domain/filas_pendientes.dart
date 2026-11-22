import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/criterios_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/datos_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';
import 'package:inventario/features/cierre_dia/domain/textos_cierre.dart';

/// Orders, payables, expiries, stock, incidents and the backup.
List<FilaCierre> filasPendientes(DatosCierreDia datos) => [
  _pedidos(datos),
  _cuentas(datos),
  _vencimientos(datos),
  _reposicion(datos),
  _incidencias(datos),
  ?_respaldo(datos),
];

FilaCierre _fila(
  String titulo,
  String detalle,
  Semaforo semaforo,
  String estado, [
  AccionCierre? accion,
]) => FilaCierre(
  grupo: GrupoCierre.pendientes,
  titulo: titulo,
  detalle: detalle,
  semaforo: semaforo,
  estado: estado,
  accion: accion,
);

String _haceDias(int dias) => 'hace ${cuantos(dias, 'día', 'días')}';

FilaCierre _pedidos(DatosCierreDia datos) {
  const titulo = 'Pedidos por recibir';
  final n = datos.pedidosPendientes;
  if (n == 0) {
    return _fila(titulo, 'No hay pedidos esperando', Semaforo.verde, 'Al día');
  }
  final dias = datos.diasPedidoMasViejo;
  final semaforo = dias > CriteriosCierre.diasPedidoRojo
      ? Semaforo.rojo
      : dias > CriteriosCierre.diasPedidoAmbar
      ? Semaforo.ambar
      : Semaforo.verde;
  final viejo = dias == 0 ? 'de hoy' : _haceDias(dias);
  return _fila(
    titulo,
    'Por recibir ${formatearDolares(datos.porRecibir)} · el más viejo, $viejo',
    semaforo,
    cuantos(n, 'pedido', 'pedidos'),
    AccionCierre.verPedidos,
  );
}

FilaCierre _cuentas(DatosCierreDia datos) {
  const titulo = 'Cuentas por pagar';
  if (datos.cuentasVencidas > 0) {
    return _fila(
      titulo,
      'Vencido ${formatearDolares(datos.deudaVencida)}',
      Semaforo.rojo,
      cuantos(datos.cuentasVencidas, 'vencida', 'vencidas'),
      AccionCierre.verCuentas,
    );
  }
  if (datos.cuentasPorVencer > 0) {
    return _fila(
      titulo,
      'Vencen en la semana',
      Semaforo.ambar,
      '${datos.cuentasPorVencer} por vencer',
      AccionCierre.verCuentas,
    );
  }
  return _fila(titulo, 'Nada vencido', Semaforo.verde, 'Al día');
}

FilaCierre _vencimientos(DatosCierreDia datos) {
  const titulo = 'Por vencer';
  final (rojos, ambar) = (datos.lotesRojos, datos.lotesAmbar);
  if (rojos > 0) {
    final mas = ambar > 0 ? ' · ${cuantos(ambar, 'lote', 'lotes')} más' : '';
    return _fila(
      titulo,
      'Ya vencidos o en 3 días o menos$mas',
      Semaforo.rojo,
      cuantos(rojos, 'lote', 'lotes'),
      AccionCierre.verVencimientos,
    );
  }
  if (ambar > 0) {
    return _fila(
      titulo,
      'Vencen esta semana',
      Semaforo.ambar,
      cuantos(ambar, 'lote', 'lotes'),
      AccionCierre.verVencimientos,
    );
  }
  return _fila(titulo, 'Nada vence esta semana', Semaforo.verde, 'Al día');
}

FilaCierre _reposicion(DatosCierreDia datos) {
  const titulo = 'Hay que reponer';
  final total = datos.agotados + datos.bajos;
  if (total == 0) {
    return _fila(
      titulo,
      'Todo por encima del mínimo',
      Semaforo.verde,
      'Al día',
    );
  }
  return _fila(
    titulo,
    [
      if (datos.agotados > 0) cuantos(datos.agotados, 'agotado', 'agotados'),
      if (datos.bajos > 0) cuantos(datos.bajos, 'bajo', 'bajos'),
    ].join(' · '),
    Semaforo.ambar,
    cuantos(total, 'producto', 'productos'),
    AccionCierre.verReposicion,
  );
}

FilaCierre _incidencias(DatosCierreDia datos) {
  const titulo = 'Incidencias con proveedores';
  final n = datos.incidenciasAbiertas;
  if (n == 0) {
    return _fila(titulo, 'Ninguna abierta', Semaforo.verde, 'Al día');
  }
  final viejas = datos.incidenciasViejas;
  return _fila(
    titulo,
    viejas == 0
        ? 'Esperando respuesta del proveedor'
        : 'Hay ${cuantos(viejas, 'abierta', 'abiertas')} de más de '
              '${CriteriosCierre.diasIncidenciaRojo} días',
    viejas > 0 ? Semaforo.rojo : Semaforo.ambar,
    cuantos(n, 'abierta', 'abiertas'),
    AccionCierre.verIncidencias,
  );
}

FilaCierre? _respaldo(DatosCierreDia datos) {
  if (!datos.respaldoDisponible) return null;
  const titulo = 'Respaldo';
  final dias = datos.diasSinRespaldo;
  if (dias == null) {
    return _fila(
      titulo,
      'Aún no hay ninguno',
      Semaforo.rojo,
      'Nunca',
      AccionCierre.respaldar,
    );
  }
  if (dias <= 0) return _fila(titulo, 'Hecho hoy', Semaforo.verde, 'Hoy');
  return _fila(
    titulo,
    'El último fue ${_haceDias(dias)}',
    dias <= CriteriosCierre.diasRespaldoAmbar ? Semaforo.ambar : Semaforo.rojo,
    'Hace ${cuantos(dias, 'día', 'días')}',
    AccionCierre.respaldar,
  );
}
