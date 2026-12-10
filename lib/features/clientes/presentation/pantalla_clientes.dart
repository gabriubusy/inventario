import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/deuda_cliente.dart';
import 'package:inventario/features/clientes/domain/resumen_por_cobrar.dart';
import 'package:inventario/features/clientes/presentation/barra_clientes.dart';
import 'package:inventario/features/clientes/presentation/dialogo_abono.dart';
import 'package:inventario/features/clientes/presentation/dialogo_cliente.dart';
import 'package:inventario/features/clientes/presentation/ficha_cliente.dart';
import 'package:inventario/features/clientes/presentation/lista_clientes.dart';
import 'package:inventario/features/clientes/presentation/resumen_clientes.dart';

/// Ctrl+U: who owes the shop. Customers on the left, the chosen one on the
/// right with its credit sales and payments.
class PantallaClientes extends StatefulWidget {
  const PantallaClientes({super.key, required this.clientes, this.aBolivares});

  static const _anchoMaximo = 1240.0;
  static const _anchoLista = 380.0;

  final ControladorClientes clientes;
  final int? Function(int)? aBolivares;

  @override
  State<PantallaClientes> createState() => _PantallaClientesState();
}

class _PantallaClientesState extends State<PantallaClientes> {
  final _busqueda = TextEditingController();
  final _focoBusqueda = FocusNode();
  var _soloConDeuda = true;
  String? _elegidoId;

  @override
  void initState() {
    super.initState();
    _busqueda.addListener(() => setState(() {}));
    // The sales may have changed since the data was last read.
    unawaited(widget.clientes.cargar());
  }

  @override
  void dispose() {
    _busqueda.dispose();
    _focoBusqueda.dispose();
    super.dispose();
  }

  List<DeudaCliente> get _todos => DeudaCliente.de(
    widget.clientes.todos,
    widget.clientes.cuentas,
    widget.clientes.hoy,
  );

  List<DeudaCliente> get _visibles {
    final buscado = normalizarParaBusqueda(_busqueda.text);
    return [
      for (final d in _todos)
        if ((!_soloConDeuda || d.debeAlgo) &&
            (buscado.isEmpty ||
                normalizarParaBusqueda(d.cliente.nombre).contains(buscado)))
          d,
    ];
  }

  Cliente? get _elegido {
    final visibles = _visibles;
    if (visibles.isEmpty) return null;
    return visibles
        .firstWhere(
          (d) => d.cliente.id == _elegidoId,
          orElse: () => visibles.first,
        )
        .cliente;
  }

  void _mover(int pasos) {
    final visibles = _visibles;
    final actual = _elegido;
    if (actual == null) return;
    final indice = visibles.indexWhere((d) => d.cliente.id == actual.id);
    final destino = (indice + pasos).clamp(0, visibles.length - 1);
    setState(() => _elegidoId = visibles[destino].cliente.id);
  }

  Future<void> _nuevo() async {
    final creado = await mostrarDialogoCliente(context, widget.clientes);
    if (creado == null || !mounted) return;
    // A new customer owes nothing yet, so "Con deuda" would hide it.
    setState(() {
      _soloConDeuda = false;
      _busqueda.clear();
      _elegidoId = creado.id;
    });
  }

  void _editar() {
    final cliente = _elegido;
    if (cliente == null) return;
    unawaited(
      mostrarDialogoCliente(context, widget.clientes, cliente: cliente),
    );
  }

  void _abonar() {
    final cliente = _elegido;
    if (cliente == null || widget.clientes.deudaDe(cliente.id) <= 0) return;
    unawaited(
      mostrarDialogoAbono(context, clientes: widget.clientes, cliente: cliente),
    );
  }

  /// Esc clears the search first, as in Productos, and then goes back.
  void _escape() {
    if (_busqueda.text.isNotEmpty) return _busqueda.clear();
    unawaited(Navigator.of(context).maybePop());
  }

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.escape): _escape,
    const SingleActivator(LogicalKeyboardKey.keyK, control: true):
        _focoBusqueda.requestFocus,
    const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
        unawaited(_nuevo()),
    const SingleActivator(LogicalKeyboardKey.keyE, control: true): _editar,
    const SingleActivator(LogicalKeyboardKey.arrowUp): () => _mover(-1),
    const SingleActivator(LogicalKeyboardKey.arrowDown): () => _mover(1),
    const SingleActivator(LogicalKeyboardKey.keyP, alt: true): _abonar,
    const SingleActivator(LogicalKeyboardKey.keyD, alt: true): () =>
        setState(() => _soloConDeuda = true),
    const SingleActivator(LogicalKeyboardKey.keyT, alt: true): () =>
        setState(() => _soloConDeuda = false),
  };

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    return AtajosDeTeclado(
      atajos: _atajos,
      child: ListenableBuilder(
        listenable: widget.clientes,
        builder: (context, _) {
          final clientes = widget.clientes;
          final elegido = _elegido;
          final resumen = ResumenPorCobrar.de(clientes.cuentas, clientes.hoy);
          return Scaffold(
            drawer: cajonDeLaApp(context),
            body: Column(
              children: [
                BarraClientes(
                  onVolver: _escape,
                  onNuevo: () => unawaited(_nuevo()),
                  onAbonar: elegido == null || clientes.deudaDe(elegido.id) <= 0
                      ? null
                      : _abonar,
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: PantallaClientes._anchoMaximo,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(espaciado.xl),
                        child: Column(
                          spacing: espaciado.lg,
                          children: [
                            ResumenClientes(
                              resumen: resumen,
                              clientes: clientes.todos.length,
                              aBolivares: widget.aBolivares,
                            ),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: espaciado.xl,
                                children: [
                                  SizedBox(
                                    width: PantallaClientes._anchoLista,
                                    child: ListaClientes(
                                      clientes: _visibles,
                                      elegidoId: elegido?.id,
                                      onElegir: (id) =>
                                          setState(() => _elegidoId = id),
                                      busqueda: _busqueda,
                                      focoBusqueda: _focoBusqueda,
                                      soloConDeuda: _soloConDeuda,
                                      onFiltro: (v) =>
                                          setState(() => _soloConDeuda = v),
                                    ),
                                  ),
                                  Expanded(
                                    child: elegido == null
                                        ? const SizedBox.shrink()
                                        : FichaCliente(
                                            cliente: elegido,
                                            cuentas: clientes.cuentasDe(
                                              elegido.id,
                                            ),
                                            abonos: clientes.abonosDe(
                                              elegido.id,
                                            ),
                                            hoy: clientes.hoy,
                                            numeroDe: (c) =>
                                                clientes.numeroDe(c.venta),
                                            onEditar: _editar,
                                            onAbonar:
                                                clientes.deudaDe(elegido.id) <=
                                                    0
                                                ? null
                                                : _abonar,
                                            aBolivares: widget.aBolivares,
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
