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
import 'package:inventario/core/textos_dinero.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/domain/resultado_registro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/boveda/presentation/aviso_boveda.dart';
import 'package:inventario/features/productos/presentation/con_etiqueta.dart';
import 'package:inventario/features/productos/presentation/interruptor_dos_opciones.dart';
import 'package:inventario/features/salidas/presentation/opciones_medio_pago.dart';

/// How often the payroll is paid, written into the note of the movement.
const _periodosNomina = ['Quincena', 'Mes', 'Semana'];

/// Alt+A add, Alt+Q take out, Alt+N payroll from the vault screen.
Future<void> mostrarDialogoMovimientoBoveda(
  BuildContext context, {
  required ControladorBoveda boveda,
  required TipoRegistroBoveda tipo,
}) => showDialog<void>(
  context: context,
  builder: (_) => DialogoMovimientoBoveda(boveda: boveda, tipo: tipo),
);

/// Put money in, take it out, or pay the payroll (one amount, not one per
/// employee): way of paying, amount and an optional note.
class DialogoMovimientoBoveda extends StatefulWidget {
  const DialogoMovimientoBoveda({
    super.key,
    required this.boveda,
    required this.tipo,
  });

  static const _ancho = 560.0;

  final ControladorBoveda boveda;

  /// Where the window starts; the first two can be switched between.
  final TipoRegistroBoveda tipo;

  @override
  State<DialogoMovimientoBoveda> createState() =>
      _DialogoMovimientoBovedaState();
}

class _DialogoMovimientoBovedaState extends State<DialogoMovimientoBoveda> {
  final _monto = TextEditingController();
  final _nota = TextEditingController();
  late var _tipo = widget.tipo;
  var _periodo = _periodosNomina.first;
  // Dollars by default, like prices.
  var _medio = MedioPago.efectivoDolares;
  String? _error;
  var _guardando = false;

  bool get _esNomina => _tipo == TipoRegistroBoveda.nomina;

  List<MedioPago> get _medios =>
      _esNomina ? MedioPago.paraNomina : MedioPago.values;

  @override
  void initState() {
    super.initState();
    _monto.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _monto.dispose();
    _nota.dispose();
    super.dispose();
  }

  int? get _entregado => parseDecimal(_monto.text, decimales: decimalesDinero);

  /// "Quedará en efectivo $: $ 2.150,00 → $ 2.650,00".
  String? get _vistaPrevia {
    final periodo = widget.boveda.abierto;
    final monto = _entregado;
    if (periodo == null || monto == null || monto <= 0) return null;
    final antes = widget.boveda.saldosDe(periodo)[_medio] ?? 0;
    final despues = antes + _tipo.signo * monto;
    return 'Quedará en ${_medio.etiqueta.toLowerCase()}: '
        '${textoEnMoneda(antes, _medio.moneda)} → '
        '${textoEnMoneda(despues, _medio.moneda)}';
  }

  Future<void> _registrar() async {
    final monto = _entregado;
    if (monto == null || monto <= 0) {
      setState(() => _error = 'Escribe el monto');
      return;
    }
    if (_guardando) return;
    setState(() => _guardando = true);
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    final nota = _nota.text.trim();
    final resultado = await widget.boveda.registrar(
      tipo: _tipo,
      medio: _medio,
      monto: monto,
      nota: _esNomina
          ? ['Nómina · $_periodo', if (nota.isNotEmpty) nota].join(' · ')
          : nota,
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    switch (resultado) {
      case RegistroBovedaGuardado(:final registro):
        navegador.pop();
        mostrarRegistroBoveda(mensajero, widget.boveda, registro);
      case BovedaSinAbrir():
        setState(() => _error = 'Abre la bóveda primero');
      case BovedaSinSaldo(:final hay):
        setState(
          () => _error =
              'En la bóveda solo hay ${textoEnMoneda(hay, _medio.moneda)} '
              'en ${_medio.etiqueta.toLowerCase()}',
        );
    }
  }

  void _elegirTipo(bool quitar) => setState(
    () =>
        _tipo = quitar ? TipoRegistroBoveda.quitar : TipoRegistroBoveda.agregar,
  );

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    // Ctrl+S saves in every window of the app.
    const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
        unawaited(_registrar()),
    if (!_esNomina) ...{
      const SingleActivator(LogicalKeyboardKey.keyA, alt: true): () =>
          _elegirTipo(false),
      const SingleActivator(LogicalKeyboardKey.keyQ, alt: true): () =>
          _elegirTipo(true),
    },
    // Each way keeps its Alt+number even when one is not offered.
    for (final medio in _medios)
      SingleActivator(teclasMedioPago[medio.index], alt: true): () =>
          setState(() => _medio = medio),
  };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final vistaPrevia = _vistaPrevia;
    final error = _error;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.all(espaciado.xl),
      child: AtajosDeTeclado(
        atajos: _atajos,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DialogoMovimientoBoveda._ancho,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(espaciado.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.lg,
              children: [
                EncabezadoDialogo(
                  titulo: _esNomina
                      ? 'Pagar nómina'
                      : 'Mover dinero de la bóveda',
                  icono: Icons.lock_outline,
                ),
                if (_esNomina)
                  ConEtiqueta(
                    etiqueta: 'Periodo',
                    child: ExcludeFocus(
                      child: Wrap(
                        spacing: espaciado.sm,
                        children: [
                          for (final p in _periodosNomina)
                            ChoiceChip(
                              label: Text(p),
                              selected: p == _periodo,
                              showCheckmark: false,
                              onSelected: (_) => setState(() => _periodo = p),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  ConEtiqueta(
                    etiqueta: 'Qué haces',
                    ayuda: 'Agregar dinero · Alt+A\nQuitar dinero · Alt+Q',
                    child: ExcludeFocus(
                      child: InterruptorDosOpciones(
                        primera: 'Agregar dinero',
                        segunda: 'Quitar dinero',
                        esSegunda: _tipo == TipoRegistroBoveda.quitar,
                        onCambiar: _elegirTipo,
                      ),
                    ),
                  ),
                ConEtiqueta(
                  etiqueta: 'Forma de pago',
                  ayuda: ayudaMediosPago(_medios),
                  child: OpcionesMedioPago(
                    medios: _medios,
                    elegido: _medio,
                    onElegir: (m) => setState(() => _medio = m),
                  ),
                ),
                TextField(
                  controller: _monto,
                  autofocus: true,
                  textAlign: TextAlign.right,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                  ],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _esNomina
                        ? 'Monto total de la nómina'
                        : 'Monto en '
                              '${_medio.moneda == Moneda.dolares ? r'$' : 'Bs'}',
                    helperText: _esNomina
                        ? 'Es un solo monto: no se anota por empleado.'
                        : vistaPrevia,
                  ),
                ),
                if (_esNomina && vistaPrevia != null)
                  Text(vistaPrevia, style: tema.textTheme.bodySmall),
                TextField(
                  controller: _nota,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nota (opcional)',
                    hintText: 'Aporte para pagar proveedores…',
                  ),
                  onSubmitted: (_) => unawaited(_registrar()),
                ),
                if (error != null)
                  Text(
                    error,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: colores.error,
                    ),
                  ),
                BotonesCrear(
                  etiqueta: switch (_tipo) {
                    TipoRegistroBoveda.agregar => 'Agregar a la bóveda',
                    TipoRegistroBoveda.quitar => 'Quitar de la bóveda',
                    TipoRegistroBoveda.nomina => 'Pagar nómina',
                  },
                  atajo: 'Ctrl+S',
                  guardando: _guardando,
                  onCrear: () => unawaited(_registrar()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
