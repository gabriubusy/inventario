import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/clientes/domain/resultado_abono.dart';
import 'package:inventario/features/clientes/presentation/aplicacion_abono.dart';
import 'package:inventario/features/clientes/presentation/aviso_abono.dart';
import 'package:inventario/features/clientes/presentation/campo_monto_abono.dart';
import 'package:inventario/features/compras/domain/cuenta_por_pagar.dart';
import 'package:inventario/features/productos/presentation/con_etiqueta.dart';
import 'package:inventario/features/salidas/presentation/opciones_medio_pago.dart';

/// Opens the payment window of [cliente]; the oldest sale with debt is the
/// one it applies to unless [cuenta] says another.
Future<void> mostrarDialogoAbono(
  BuildContext context, {
  required ControladorClientes clientes,
  required Cliente cliente,
  CuentaPorCobrar? cuenta,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      DialogoAbono(clientes: clientes, cliente: cliente, cuentaInicial: cuenta),
);

/// A customer pays on one of their credit sales: way of paying, amount
/// (empty = all of it) and a note. It enters the open till.
class DialogoAbono extends StatefulWidget {
  const DialogoAbono({
    super.key,
    required this.clientes,
    required this.cliente,
    this.cuentaInicial,
  });

  static const _ancho = 600.0;

  final ControladorClientes clientes;
  final Cliente cliente;
  final CuentaPorCobrar? cuentaInicial;

  @override
  State<DialogoAbono> createState() => _DialogoAbonoState();
}

class _DialogoAbonoState extends State<DialogoAbono> {
  final _monto = TextEditingController();
  final _nota = TextEditingController();
  final _focoMonto = FocusNode();
  var _medio = MedioPago.efectivoDolares;
  String? _facturaId;
  String? _error;
  var _guardando = false;

  @override
  void initState() {
    super.initState();
    _facturaId = widget.cuentaInicial?.venta.id;
    _monto.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _monto.dispose();
    _nota.dispose();
    _focoMonto.dispose();
    super.dispose();
  }

  int? get _tasa => widget.clientes.tasaDeHoy;

  String get _simbolo => _medio.moneda == Moneda.dolares ? r'$' : 'Bs';

  /// Sales still owing, oldest first.
  List<CuentaPorCobrar> get _pendientes => [
    for (final c in widget.clientes.cuentasDe(widget.cliente.id))
      if (c.debe > 0) c,
  ];

  CuentaPorCobrar? get _cuenta {
    final pendientes = _pendientes;
    if (pendientes.isEmpty) return null;
    return pendientes.firstWhere(
      (c) => c.venta.id == _facturaId,
      orElse: () => pendientes.first,
    );
  }

  int? get _entregado => parseDecimal(_monto.text, decimales: decimalesDinero);

  /// What the typed amount covers in dollars; null while not valid.
  int? get _cubre {
    final entregado = _entregado;
    return entregado == null ? null : aDolares(entregado, _medio.moneda, _tasa);
  }

  void _elegirMedio(MedioPago medio) {
    setState(() {
      _medio = medio;
      _monto.clear();
    });
    _focoMonto.requestFocus();
  }

  /// Alt+F: the next sale with debt, for paying a newer one first.
  void _otraFactura() {
    final pendientes = _pendientes;
    final actual = _cuenta;
    if (pendientes.length < 2 || actual == null) return;
    final siguiente = (pendientes.indexOf(actual) + 1) % pendientes.length;
    setState(() {
      _facturaId = pendientes[siguiente].venta.id;
      _monto.clear();
    });
  }

  /// What paying all of the chosen sale takes in the medio's currency.
  int? get _todoEnMoneda {
    final cuenta = _cuenta;
    return cuenta == null ? null : enMoneda(cuenta.debe, _medio.moneda, _tasa);
  }

  Future<void> _registrar() async {
    final cuenta = _cuenta;
    if (_guardando || cuenta == null) return;
    // Empty pays everything, as in a payment to a supplier.
    final entregado = _monto.text.trim().isEmpty ? _todoEnMoneda : _entregado;
    if (entregado == null || entregado <= 0) {
      setState(
        () => _error = _medio.moneda == Moneda.bolivares && _tasa == null
            ? 'Falta la tasa de hoy para cobrar en bolívares: ponla con '
                  'Ctrl+T en el inicio, o cobra en dólares'
            : 'Escribe cuánto paga',
      );
      return;
    }
    setState(() => _guardando = true);
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    final texto = _nota.text.trim();
    final resultado = await widget.clientes.abonar(
      cuenta,
      medio: _medio,
      entregado: entregado,
      referencia: _medio.conReferencia ? texto : '',
      nota: _medio.conReferencia ? '' : texto,
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    switch (resultado) {
      case AbonoRegistrado(:final abono, :final debe):
        navegador.pop();
        mostrarAvisoAbono(
          mensajero,
          widget.clientes,
          widget.cliente,
          abono,
          debe: debe,
        );
      case AbonoExcede(:final debe):
        setState(
          () => _error =
              'Esa factura solo debe ${formatearDolares(debe)}: abona '
              'menos o elige otra con Alt+F',
        );
      case AbonoSinTasa():
        setState(
          () => _error =
              'Falta la tasa de hoy para cobrar en bolívares: ponla con '
              'Ctrl+T en el inicio, o cobra en dólares',
        );
    }
  }

  // Each way keeps its number from the sale window, even with one missing.
  Map<ShortcutActivator, VoidCallback> get _atajos => {
    // Ctrl+S saves in every window of the app.
    const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
        unawaited(_registrar()),
    for (final medio in MedioPago.values)
      SingleActivator(teclasMedioPago[medio.index], alt: true): () =>
          _elegirMedio(medio),
    const SingleActivator(LogicalKeyboardKey.keyF, alt: true): _otraFactura,
  };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final cuenta = _cuenta;
    final deuda = widget.clientes.deudaDe(widget.cliente.id);
    final pendientes = _pendientes;
    final vencidas = pendientes
        .where((c) => c.estado(widget.clientes.hoy) == EstadoCobro.vencida)
        .length;
    final error = _error;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.all(espaciado.xl),
      child: AtajosDeTeclado(
        atajos: _atajos,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: DialogoAbono._ancho),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(espaciado.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.lg,
              children: [
                EncabezadoDialogo(
                  titulo: 'Abono de ${widget.cliente.nombre}',
                  icono: Icons.payments_outlined,
                ),
                Text(
                  'Debe ${formatearDolares(deuda)} · '
                  '${pendientes.length} ${pendientes.length == 1 ? 'factura' : 'facturas'}'
                  '${vencidas > 0 ? ', $vencidas vencidas' : ''}',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (cuenta == null)
                  Text(
                    'Este cliente no debe nada.',
                    style: tema.textTheme.titleSmall,
                  )
                else ...[
                  ConEtiqueta(
                    etiqueta: 'Forma de pago',
                    ayuda: ayudaMediosPago(),
                    child: OpcionesMedioPago(
                      elegido: _medio,
                      onElegir: _elegirMedio,
                    ),
                  ),
                  CampoMontoAbono(
                    controlador: _monto,
                    foco: _focoMonto,
                    simbolo: _simbolo,
                    equivale: _medio.moneda == Moneda.dolares || _cubre == null
                        ? null
                        : '= ${formatearDolares(_cubre!)}',
                    onEnter: () => unawaited(_registrar()),
                  ),
                  if (_medio.moneda == Moneda.bolivares)
                    Text(
                      _tasa == null
                          ? 'No hay tasa de hoy: cobra en dólares o ponla '
                                'con Ctrl+T.'
                          : 'Tasa de hoy ${formatDecimal(_tasa!, decimales: decimalesDinero, minDecimales: decimalesDinero)} Bs por \$ · '
                                'se guarda con el abono.',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                  AplicacionAbono(
                    cuenta: cuenta,
                    numero: widget.clientes.numeroDe(cuenta.venta),
                    cubre: _monto.text.trim().isEmpty ? cuenta.debe : _cubre,
                    deuda: deuda,
                    otras: pendientes.length > 1,
                    entra: _entraEnCaja(),
                  ),
                  TextField(
                    controller: _nota,
                    onSubmitted: (_) => unawaited(_registrar()),
                    decoration: InputDecoration(
                      labelText: _medio.conReferencia
                          ? 'Referencia (opcional)'
                          : 'Nota (opcional)',
                    ),
                  ),
                ],
                if (error != null)
                  Text(
                    error,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: colores.error,
                    ),
                  ),
                BotonesCrear(
                  etiqueta: 'Registrar abono',
                  atajo: 'Ctrl+S',
                  guardando: _guardando || cuenta == null,
                  onCrear: () => unawaited(_registrar()),
                ),
                Text(
                  'Esc cierra',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: colores.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// What goes into the till, in the currency it is handed over in.
  String? _entraEnCaja() {
    final entregado = _monto.text.trim().isEmpty ? _todoEnMoneda : _entregado;
    if (entregado == null || entregado <= 0) return null;
    return _medio.moneda == Moneda.dolares
        ? formatearDolares(entregado)
        : formatearBolivares(entregado);
  }
}
