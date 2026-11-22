import 'package:flutter/foundation.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/reducciones_credito.dart';
import 'package:inventario/features/clientes/domain/repositorio_abonos.dart';
import 'package:inventario/features/clientes/domain/repositorio_clientes.dart';
import 'package:inventario/features/clientes/domain/resultado_abono.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';
import 'package:inventario/features/compras/domain/cuenta_por_pagar.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/recibos/domain/armar_recibo.dart';
import 'package:inventario/features/salidas/domain/repositorio_ventas.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

/// Customers, what they owe from credit sales and what they paid on it.
class ControladorClientes extends ChangeNotifier {
  ControladorClientes(
    this._clientes,
    this._abonos,
    this._ventas, {
    this._movimientos,
    this._tasaDeHoy,
    this._ahora = DateTime.now,
  });

  final RepositorioClientes _clientes;
  final RepositorioAbonos _abonos;
  final RepositorioVentas _ventas;

  /// Cancelled and returned lines shrink the debt of their credit sale.
  final ControladorMovimientos? _movimientos;
  final int? Function()? _tasaDeHoy;
  final DateTime Function() _ahora;
  List<Cliente> _lista = const [];
  List<AbonoCliente> _abonosHechos = const [];
  List<Venta> _todasLasVentas = const [];
  List<Venta> _ventasACredito = const [];
  AbonoCliente? _ultimoAbono;

  DateTime get hoy => _ahora();
  int? get tasaDeHoy => _tasaDeHoy?.call();

  /// Sorted by name.
  List<Cliente> get todos => _lista;

  /// Every payment ever made; the till reads its own days from it.
  List<AbonoCliente> get abonos => _abonosHechos;

  Cliente? buscar(String id) {
    for (final cliente in _lista) {
      if (cliente.id == id) return cliente;
    }
    return null;
  }

  /// Every credit sale, oldest first, with what is left of it. It walks the
  /// history, so it is kept until the lists it comes from are replaced.
  List<CuentaPorCobrar> get cuentas {
    final lineas = _movimientos?.todos;
    if (_cuentasHechas case final hechas?
        when identical(_hechasCon.ventas, _ventasACredito) &&
            identical(_hechasCon.abonos, _abonosHechos) &&
            identical(_hechasCon.lineas, lineas)) {
      return hechas;
    }
    final reducido = reduccionesPorVenta(lineas ?? const <Movimiento>[]);
    final abonosPorVenta = <String, List<AbonoCliente>>{};
    for (final abono in _abonosHechos) {
      (abonosPorVenta[abono.ventaId] ??= []).add(abono);
    }
    _hechasCon = (
      ventas: _ventasACredito,
      abonos: _abonosHechos,
      lineas: lineas,
    );
    return _cuentasHechas = [
      for (final venta in _ventasACredito)
        CuentaPorCobrar(
          venta: venta,
          abonos: abonosPorVenta[venta.id] ?? const [],
          reducido: reducido[venta.id] ?? 0,
        ),
    ];
  }

  List<CuentaPorCobrar>? _cuentasHechas;
  ({List<Venta>? ventas, List<AbonoCliente>? abonos, List<Movimiento>? lineas})
  _hechasCon = (ventas: null, abonos: null, lineas: null);

  CuentaPorCobrar? cuentaDe(String ventaId) {
    for (final cuenta in cuentas) {
      if (cuenta.venta.id == ventaId) return cuenta;
    }
    return null;
  }

  /// A customer's credit sales, oldest first, with or without debt.
  List<CuentaPorCobrar> cuentasDe(String clienteId) => [
    for (final cuenta in cuentas)
      if (cuenta.venta.clienteId == clienteId) cuenta,
  ];

  /// What a customer owes in all, in dollar hundredths.
  int deudaDe(String clienteId) =>
      cuentasDe(clienteId).fold(0, (suma, cuenta) => suma + cuenta.debe);

  /// The customer's overdue debt, in dollar hundredths.
  int vencidoDe(String clienteId) => cuentasDe(clienteId).fold(
    0,
    (suma, c) => suma + (c.estado(hoy) == EstadoCobro.vencida ? c.debe : 0),
  );

  /// Payments a customer made, newest first.
  List<AbonoCliente> abonosDe(String clienteId) => [
    for (final abono in _abonosHechos.reversed)
      if (abono.clienteId == clienteId) abono,
  ];

  /// What was paid on one sale; a sale with any can't be cancelled whole.
  List<AbonoCliente> abonosDeVenta(String ventaId) => [
    for (final abono in _abonosHechos)
      if (abono.ventaId == ventaId) abono,
  ];

  Future<void> cargar() async {
    _lista = _ordenados(await _clientes.obtenerTodos());
    _abonosHechos = await _abonos.obtenerTodos();
    _ponerVentas(await _ventas.obtenerTodas());
    notifyListeners();
  }

  Future<ResultadoGuardarCliente> crear(DatosCliente datos) async {
    final resultado = await _clientes.crear(datos);
    if (resultado case ClienteGuardado(:final cliente)) {
      _lista = _ordenados([..._lista, cliente]);
      notifyListeners();
    }
    return resultado;
  }

  Future<ResultadoGuardarCliente> actualizar(
    String id,
    DatosCliente datos,
  ) async {
    final resultado = await _clientes.actualizar(id, datos);
    if (resultado case ClienteGuardado(:final cliente)) {
      _lista = _ordenados([
        for (final c in _lista)
          if (c.id == id) cliente else c,
      ]);
      notifyListeners();
    }
    return resultado;
  }

  /// A sale was just registered; the credit ones become debts.
  void ventaRegistrada(Venta venta) {
    _ponerVentas([..._todasLasVentas, venta]);
    if (venta.esACredito) notifyListeners();
  }

  /// "V-004": its place among the day tickets, as its receipt says.
  String numeroDe(Venta venta) => numeroDeTicket(venta, _todasLasVentas);

  /// The sale was undone: its debt goes with it.
  void ventaQuitada(String ventaId) {
    final eraDeuda = _ventasACredito.any((v) => v.id == ventaId);
    _ponerVentas([
      for (final v in _todasLasVentas)
        if (v.id != ventaId) v,
    ]);
    if (eraDeuda) notifyListeners();
  }

  void _ponerVentas(List<Venta> ventas) {
    _todasLasVentas = ventas;
    _ventasACredito = [
      for (final venta in ventas)
        if (venta.esACredito) venta,
    ];
  }

  /// A customer pays all or part of one credit sale. [entregado] is in the
  /// medio's currency; bolívares are turned into dollars at today's rate.
  Future<ResultadoAbono> abonar(
    CuentaPorCobrar cuenta, {
    required MedioPago medio,
    required int entregado,
    String referencia = '',
    String nota = '',
  }) async {
    final tasa = tasaDeHoy;
    final convertido = aDolares(entregado, medio.moneda, tasa);
    if (convertido == null) return const AbonoSinTasa();
    final debe = cuentaDe(cuenta.venta.id)?.debe ?? cuenta.debe;
    // Bolívares round to the cent; one over the debt is paying it all.
    final redondeo = medio.moneda == Moneda.bolivares && convertido == debe + 1;
    final monto = redondeo ? debe : convertido;
    if (monto <= 0 || monto > debe) return AbonoExcede(debe: debe);
    final guardado = await _abonos.crear(
      AbonoCliente(
        clienteId: cuenta.venta.clienteId ?? '',
        ventaId: cuenta.venta.id,
        fecha: _ahora(),
        medio: medio,
        monto: monto,
        entregado: entregado,
        tasa: medio.moneda == Moneda.bolivares ? tasa : null,
        referencia: referencia,
        nota: nota,
      ),
    );
    _ultimoAbono = guardado;
    _abonosHechos = [..._abonosHechos, guardado];
    notifyListeners();
    return AbonoRegistrado(guardado, debe: debe - monto);
  }

  /// Takes the last payment back, unless the customer did anything else
  /// since (another payment or a new credit sale).
  Future<bool> deshacerAbono() async {
    final abono = _ultimoAbono;
    if (abono == null) return false;
    _ultimoAbono = null;
    final despues = _ventasACredito.any(
      (v) => v.clienteId == abono.clienteId && v.fecha.isAfter(abono.fecha),
    );
    if (despues || _abonosHechos.last.id != abono.id) return false;
    await _abonos.borrar(abono.id);
    _abonosHechos = [
      for (final a in _abonosHechos)
        if (a.id != abono.id) a,
    ];
    notifyListeners();
    return true;
  }

  List<Cliente> _ordenados(List<Cliente> clientes) => [...clientes]
    ..sort(
      (a, b) =>
          normalizarParaBusqueda(a.nombre)
              .compareTo(normalizarParaBusqueda(b.nombre)),
    );
}
