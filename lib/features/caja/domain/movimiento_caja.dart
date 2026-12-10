import 'package:inventario/core/medio_pago.dart';

/// What moved money in or out of the till.
enum TipoMovimientoCaja {
  apertura('Apertura'),
  venta('Venta'),
  abonoCliente('Abono de cliente'),
  devolucion('Devolución'),
  gasto('Gasto'),
  ingreso('Ingreso'),
  proveedor('Proveedor'),

  /// The till's closing count going into the vault, and the cash the vault
  /// hands the till when it opens; both are seen from the vault.
  cierreCaja('Cierre de caja'),
  fondoCaja('Fondo de caja'),
  agregar('Agregar'),
  quitar('Quitar'),
  nomina('Nómina');

  const TipoMovimientoCaja(this.etiqueta);

  final String etiqueta;

  /// The till screen lists only these; the rest will live in the vault.
  bool get esDeVentas => switch (this) {
    apertura || venta || devolucion || abonoCliente => true,
    gasto ||
    ingreso ||
    proveedor ||
    cierreCaja ||
    fondoCaja ||
    agregar ||
    quitar ||
    nomina => false,
  };
}

/// One line of the till's day. A mixed payment touches several medios,
/// so the amounts go per medio, signed: positive comes in.
class MovimientoCaja {
  const MovimientoCaja({
    required this.fecha,
    required this.tipo,
    required this.detalle,
    required this.montos,
  });

  final DateTime fecha;
  final TipoMovimientoCaja tipo;
  final String detalle;

  /// Hundredths of each medio's currency.
  final Map<MedioPago, int> montos;

  @override
  bool operator ==(Object other) =>
      other is MovimientoCaja &&
      other.fecha == fecha &&
      other.tipo == tipo &&
      other.detalle == detalle &&
      other.montos.length == montos.length &&
      other.montos.entries.every((e) => montos[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    fecha,
    tipo,
    detalle,
    Object.hashAllUnordered(montos.entries.map((e) => (e.key, e.value))),
  );
}
