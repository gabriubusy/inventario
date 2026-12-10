import 'package:flutter/foundation.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/domain/movimientos_boveda.dart';
import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';
import 'package:inventario/features/boveda/domain/repositorio_boveda.dart';
import 'package:inventario/features/boveda/domain/resultado_registro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/domain/caja.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/domain/compra.dart';
import 'package:inventario/features/compras/domain/pago.dart';
import 'package:inventario/features/devoluciones_proveedor/application/controlador_devoluciones_proveedor.dart';
import 'package:inventario/features/devoluciones_proveedor/domain/devolucion_proveedor.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/gastos/domain/gasto.dart';

/// The vault: everything that moves money apart from sales, the owner's
/// own deposits, withdrawals and payroll, and its count when closing.
class ControladorBoveda extends ChangeNotifier {
  ControladorBoveda(
    this._repositorio, {
    this._compras,
    this._gastos,
    this._devolucionesProveedor,
    this._caja,
    this._tasaDeHoy,
    this._ahora = DateTime.now,
  });

  final RepositorioBoveda _repositorio;
  final ControladorCompras? _compras;

  /// What each till handed over when closing enters the vault.
  final ControladorCaja? _caja;
  final ControladorGastos? _gastos;
  final ControladorDevolucionesProveedor? _devolucionesProveedor;
  final int? Function()? _tasaDeHoy;
  final DateTime Function() _ahora;
  List<PeriodoBoveda> _periodos = const [];
  List<RegistroBoveda> _registros = const [];
  RegistroBoveda? _ultimoRegistro;
  PeriodoBoveda? _antesDelCierre;
  Future<PeriodoBoveda>? _abriendo;

  int? get tasaDeHoy => _tasaDeHoy?.call();

  /// The period open now; null before the first one and after closing.
  PeriodoBoveda? get abierto {
    for (final periodo in _periodos) {
      if (periodo.estaAbierto) return periodo;
    }
    return null;
  }

  /// The period closed last; null before the first closing.
  PeriodoBoveda? get ultimoCerrado {
    PeriodoBoveda? ultimo;
    for (final periodo in _periodos) {
      if (!periodo.estaAbierto &&
          (ultimo == null || periodo.cerrada!.isAfter(ultimo.cerrada!))) {
        ultimo = periodo;
      }
    }
    return ultimo;
  }

  /// What the last closing counted, offered as the next opening.
  Map<MedioPago, int> get ultimoContado => ultimoCerrado?.contado ?? const {};

  /// Walks the whole history, so it is kept until one of the lists it was
  /// made from is replaced (every controller swaps its list on a change).
  _Entradas? _hechoCon;
  List<MovimientoCaja>? _movimientosHechos;
  Map<MedioPago, int>? _saldosHechos;

  List<MovimientoCaja> movimientosDe(PeriodoBoveda periodo) {
    final entradas = _entradasDe(periodo);
    if (_movimientosHechos case final hechos? when entradas == _hechoCon) {
      return hechos;
    }
    final movimientos = movimientosDeBoveda(
      periodo: periodo,
      registros: entradas.registros,
      cajas: entradas.cajas,
      compras: entradas.compras,
      pagos: entradas.pagos,
      gastos: entradas.gastos,
      devolucionesProveedor: entradas.devoluciones,
    );
    _hechoCon = entradas;
    _saldosHechos = null;
    return _movimientosHechos = movimientos;
  }

  Map<MedioPago, int> saldosDe(PeriodoBoveda periodo) {
    final movimientos = movimientosDe(periodo);
    return _saldosHechos ??= saldosDeCaja(movimientos);
  }

  _Entradas _entradasDe(PeriodoBoveda periodo) => (
    periodo: periodo,
    registros: _registros,
    cajas: _caja?.todas ?? const [],
    compras: _compras?.compras ?? const [],
    pagos: _compras?.pagos ?? const [],
    gastos: _gastos?.todos ?? const [],
    devoluciones: _devolucionesProveedor?.todas ?? const [],
  );

  Future<void> cargar() async {
    _periodos = await _repositorio.obtenerPeriodos();
    _registros = await _repositorio.obtenerRegistros();
    notifyListeners();
  }

  /// Returns the period already open instead of opening a second one, even
  /// when Enter is pressed twice while the first is being saved.
  Future<PeriodoBoveda> abrir(Map<MedioPago, int> fondo) async {
    if (abierto case final ya?) return ya;
    if (_abriendo case final enCurso?) return enCurso;
    final abriendo = _repositorio.abrir(
      PeriodoBoveda(
        abierta: _ahora(),
        fondo: {
          for (final MapEntry(key: medio, value: monto) in fondo.entries)
            if (monto != 0) medio: monto,
        },
      ),
    );
    _abriendo = abriendo;
    try {
      final nuevo = await abriendo;
      _periodos = [..._periodos, nuevo];
      notifyListeners();
      return nuevo;
    } finally {
      _abriendo = null;
    }
  }

  /// Puts in or takes out [monto] (positive, in the currency of [medio]).
  /// Taking out never goes below what there is of that way of paying.
  Future<ResultadoRegistroBoveda> registrar({
    required TipoRegistroBoveda tipo,
    required MedioPago medio,
    required int monto,
    String nota = '',
  }) async {
    final periodo = abierto;
    if (periodo == null) return const BovedaSinAbrir();
    if (tipo.signo < 0) {
      final hay = saldosDe(periodo)[medio] ?? 0;
      if (monto > hay) return BovedaSinSaldo(medio: medio, hay: hay);
    }
    final guardado = await _repositorio.crearRegistro(
      RegistroBoveda(
        fecha: _ahora(),
        tipo: tipo,
        medio: medio,
        monto: monto,
        nota: nota,
      ),
    );
    _ultimoRegistro = guardado;
    _registros = [..._registros, guardado];
    notifyListeners();
    return RegistroBovedaGuardado(guardado);
  }

  /// Only while [registro] is still the last one noted by hand.
  Future<bool> deshacerRegistro(RegistroBoveda registro) async {
    if (_ultimoRegistro?.id != registro.id) return false;
    _ultimoRegistro = null;
    await _repositorio.quitarRegistro(registro.id);
    _registros = [
      for (final r in _registros)
        if (r.id != registro.id) r,
    ];
    notifyListeners();
    return true;
  }

  /// Closes the open period with what was counted of each way of paying.
  Future<PeriodoBoveda?> cerrar(
    Map<MedioPago, int> contado, {
    String nota = '',
  }) async {
    final periodo = abierto;
    if (periodo == null) return null;
    final cerrado = periodo.cerradoCon(
      fecha: _ahora(),
      contado: contado,
      nota: nota,
    );
    await _repositorio.guardarCierre(cerrado);
    _antesDelCierre = periodo;
    _periodos = [for (final p in _periodos) p.id == periodo.id ? cerrado : p];
    notifyListeners();
    return cerrado;
  }

  /// Opens again the period just closed, unless another was opened since.
  Future<bool> deshacerCierre() async {
    final antes = _antesDelCierre;
    _antesDelCierre = null;
    if (antes == null || abierto != null) return false;
    await _repositorio.guardarCierre(antes);
    _periodos = [for (final p in _periodos) p.id == antes.id ? antes : p];
    notifyListeners();
    return true;
  }
}

/// What the vault's figures are made of; two are equal when every list is
/// the very same object, which is how a change is spotted.
typedef _Entradas = ({
  PeriodoBoveda periodo,
  List<RegistroBoveda> registros,
  List<Caja> cajas,
  List<Compra> compras,
  List<Pago> pagos,
  List<Gasto> gastos,
  List<DevolucionProveedor> devoluciones,
});
