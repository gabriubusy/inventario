import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/caja/domain/caja.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/compras/domain/compra.dart';
import 'package:inventario/features/compras/domain/pago.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/devolucion_proveedor.dart';
import 'package:inventario/features/gastos/domain/gasto.dart';

/// Everything that moved money other than sales while [periodo] was open,
/// newest first: expenses, other income, supplier payments, what each till
/// handed over when closing (and took as its opening cash) and what the
/// owner put in or took out by hand. The sales themselves belong to the
/// till.
List<MovimientoCaja> movimientosDeBoveda({
  required PeriodoBoveda periodo,
  List<RegistroBoveda> registros = const [],
  List<Caja> cajas = const [],
  List<Compra> compras = const [],
  List<Pago> pagos = const [],
  List<Gasto> gastos = const [],
  List<DevolucionProveedor> devolucionesProveedor = const [],
}) {
  // The till's own builder already knows how each of these moves money.
  final movimientos = movimientosDeCaja(
    caja: Caja(abierta: periodo.abierta, cerrada: periodo.cerrada),
    compras: compras,
    pagos: pagos,
    gastos: gastos,
    devolucionesProveedor: devolucionesProveedor,
  );
  if (periodo.fondo.isNotEmpty) {
    movimientos.add(
      MovimientoCaja(
        fecha: periodo.abierta,
        tipo: TipoMovimientoCaja.apertura,
        detalle: 'Saldo con el que empezó',
        montos: periodo.fondo,
      ),
    );
  }
  for (final caja in cajas) {
    // The drawer's opening cash comes out of the vault, and at closing
    // everything counted goes back in; the pair nets to the day's takings.
    if (caja.fondo.isNotEmpty && periodo.incluye(caja.abierta)) {
      movimientos.add(
        MovimientoCaja(
          fecha: caja.abierta,
          tipo: TipoMovimientoCaja.fondoCaja,
          detalle: 'Fondo para la caja',
          montos: {
            for (final MapEntry(key: medio, value: monto) in caja.fondo.entries)
              medio: -monto,
          },
        ),
      );
    }
    final contado = {
      for (final MapEntry(key: medio, value: monto) in caja.contado.entries)
        if (monto != 0) medio: monto,
    };
    if (caja.cerrada case final cerrada?
        when contado.isNotEmpty && periodo.incluye(cerrada)) {
      movimientos.add(
        MovimientoCaja(
          fecha: cerrada,
          tipo: TipoMovimientoCaja.cierreCaja,
          detalle: 'Lo contado al cerrar la caja',
          montos: contado,
        ),
      );
    }
  }
  for (final registro in registros) {
    if (!periodo.incluye(registro.fecha)) continue;
    movimientos.add(
      MovimientoCaja(
        fecha: registro.fecha,
        tipo: switch (registro.tipo) {
          TipoRegistroBoveda.agregar => TipoMovimientoCaja.agregar,
          TipoRegistroBoveda.quitar => TipoMovimientoCaja.quitar,
          TipoRegistroBoveda.nomina => TipoMovimientoCaja.nomina,
        },
        detalle: registro.nota.isEmpty ? registro.tipo.etiqueta : registro.nota,
        montos: {registro.medio: registro.conSigno},
      ),
    );
  }
  return movimientos..sort((a, b) => b.fecha.compareTo(a.fecha));
}
