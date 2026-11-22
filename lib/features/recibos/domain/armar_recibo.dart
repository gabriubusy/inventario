import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/recibos/domain/linea_recibo.dart';
import 'package:inventario/features/recibos/domain/pago_recibo.dart';
import 'package:inventario/features/recibos/domain/recibo.dart';
import 'package:inventario/features/salidas/domain/resumen_cobro.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

/// "V-004": this sale's place among the day's tickets, oldest first. It
/// stays put because sales are never deleted (a cancelled one only turns
/// crossed out), so a reprint carries the same number.
String numeroDeTicket(Venta venta, Iterable<Venta> todas) {
  var puesto = 1;
  for (final otra in todas) {
    if (otra.id == venta.id) continue;
    final mismoDia =
        otra.fecha.year == venta.fecha.year &&
        otra.fecha.month == venta.fecha.month &&
        otra.fecha.day == venta.fecha.day;
    if (mismoDia && otra.fecha.isBefore(venta.fecha)) puesto++;
  }
  return 'V-${puesto.toString().padLeft(3, '0')}';
}

/// The receipt of [venta]. [lineas] are the sale movements that carry its
/// id; cancelled ones are left out. Null when none is left to print.
Recibo? armarRecibo({
  required Venta venta,
  required Iterable<Movimiento> lineas,
  required Iterable<Venta> todas,
  DatosNegocio negocio = const DatosNegocio(),
  String cliente = '',
}) {
  final vigentes = [
    for (final m in lineas)
      if (!m.anulada)
        LineaRecibo(
          producto: m.producto,
          marca: m.marca,
          unidad: m.forma.unidad,
          cantidad: m.cantidad,
          piezas: m.piezas,
          importe: m.importe,
        ),
  ];
  if (vigentes.isEmpty) return null;
  final tasa = venta.tasa;
  final cobro = ResumenCobro(
    total: venta.total,
    pagos: venta.pagos,
    tasa: tasa ?? 0,
  );
  return Recibo(
    negocio: negocio,
    numero: numeroDeTicket(venta, todas),
    fecha: venta.fecha,
    lineas: vigentes,
    total: venta.total,
    totalBolivares: tasa == null
        ? null
        : dividirRedondeando(venta.total * tasa, 100),
    tasa: tasa,
    pagos: [
      for (final p in venta.pagos)
        PagoRecibo(medio: p.medio, monto: p.monto, referencia: p.referencia),
    ],
    vuelto: cobro.vuelto,
    vueltoBolivares: cobro.vueltoEnBolivares,
    lista: venta.lista,
    credito: venta.esACredito ? venta.credito : 0,
    cliente: cliente,
  );
}
