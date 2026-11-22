import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/application/controlador_pedido_sugerido.dart';
import 'package:inventario/features/compras/domain/pedido_sugerido.dart';
import 'package:inventario/features/compras/domain/resultados_pedido_sugerido.dart';
import 'package:inventario/features/compras/presentation/aviso_pedidos_sugeridos.dart';
import 'package:inventario/features/compras/presentation/grupo_pedido_sugerido.dart';
import 'package:inventario/features/compras/presentation/seccion_pago_compra.dart';
import 'package:inventario/features/productos/presentation/con_etiqueta.dart';

/// F2 when something is low: the order already built, one block per
/// supplier. Pops true when the user asks for a blank order instead.
class DialogoPedidoSugerido extends StatefulWidget {
  const DialogoPedidoSugerido({
    super.key,
    required this.compras,
    required this.sugerido,
    this.proveedores = const [],
  });

  static const _ancho = 920.0;
  static const _diasCredito = '15';

  final ControladorCompras compras;
  final PedidoSugerido sugerido;
  final List<String> proveedores;

  @override
  State<DialogoPedidoSugerido> createState() => _DialogoPedidoSugeridoState();
}

class _DialogoPedidoSugeridoState extends State<DialogoPedidoSugerido> {
  late final _controlador = ControladorPedidoSugerido(
    widget.compras,
    widget.sugerido,
  );
  final _dias = TextEditingController(text: DialogoPedidoSugerido._diasCredito);
  var _credito = true;
  var _medio = MedioPago.efectivoDolares;
  String? _error;
  var _guardando = false;

  @override
  void initState() {
    super.initState();
    _dias.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controlador.dispose();
    _dias.dispose();
    super.dispose();
  }

  DateTime? get _vence {
    final dias = int.tryParse(_dias.text);
    if (dias == null || dias <= 0) return null;
    final hoy = widget.compras.hoy;
    return DateTime(hoy.year, hoy.month, hoy.day + dias);
  }

  Future<void> _registrar() async {
    if (_guardando) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    final resultado = await _controlador.registrar(
      credito: _credito,
      dias: int.tryParse(_dias.text),
      medio: _medio,
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    switch (resultado) {
      case PedidosRegistrados(:final compras):
        mostrarPedidosSugeridosRegistrados(mensajero, widget.compras, compras);
        navegador.pop();
      case PedidosParciales(:final compras, :final motivo):
        mostrarPedidosSugeridosRegistrados(mensajero, widget.compras, compras);
        setState(() => _error = 'Se registraron ${compras.length}; $motivo');
      case PedidoIncompleto(:final motivo):
        setState(() => _error = motivo);
      case PedidoSinLineas():
        setState(() => _error = 'No hay ninguna línea marcada');
      case PedidoSinTasa():
        setState(
          () => _error =
              'Falta la tasa de hoy para pagar en bolívares (Ctrl+T en el '
              'inicio), o págala en dólares o a crédito',
        );
    }
  }

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
        unawaited(_registrar()),
    const SingleActivator(LogicalKeyboardKey.keyQ, alt: true): () =>
        setState(() => _credito = false),
    const SingleActivator(LogicalKeyboardKey.keyW, alt: true): () =>
        setState(() => _credito = true),
    for (final (i, tecla) in teclasMedio.indexed)
      SingleActivator(tecla, alt: true): () {
        if (!_credito) {
          setState(() => _medio = MedioPago.paraProveedores[i]);
        }
      },
  };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.all(espaciado.xl),
      child: AtajosDeTeclado(
        atajos: _atajos,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DialogoPedidoSugerido._ancho,
          ),
          child: ListenableBuilder(
            listenable: _controlador,
            builder: (context, _) {
              final pedidos = _controlador.pedidosPorHacer;
              return SingleChildScrollView(
                padding: EdgeInsets.all(espaciado.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: espaciado.lg,
                  children: [
                    const EncabezadoDialogo(
                      titulo: 'Pedido a proveedor',
                      icono: Icons.download_outlined,
                    ),
                    Text(
                      'Sugerido con lo que falta para llegar al doble del '
                      'mínimo · ${widget.sugerido.lineas} líneas · '
                      '${_controlador.grupos.length} proveedores. '
                      'Todo se puede editar.',
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                    if (_controlador.sinMarca.isNotEmpty)
                      Text(
                        'Sin marca todavía, no entran aquí: '
                        '${_controlador.sinMarca.join(', ')}. Añade su marca '
                        'en Productos o en un pedido en blanco.',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: colores.error,
                        ),
                      ),
                    for (final grupo in _controlador.grupos)
                      GrupoPedidoSugerido(
                        key: ValueKey(grupo.clave),
                        grupo: grupo,
                        controlador: _controlador,
                        proveedores: widget.proveedores,
                        hoy: widget.compras.hoy,
                      ),
                    ConEtiqueta(
                      etiqueta: '¿Cómo se paga?',
                      ayuda: ayudaPagoCompra,
                      child: SeccionPagoCompra(
                        credito: _credito,
                        dias: _dias,
                        vence: _vence,
                        medio: _medio,
                        onCredito: (c) => setState(() => _credito = c),
                        onMedio: (m) => setState(() => _medio = m),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pedidos == 1
                                ? 'Total del pedido'
                                : 'Total de los $pedidos pedidos',
                            style: tema.textTheme.bodyMedium?.copyWith(
                              color: colores.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Text(
                          formatearDolares(_controlador.total),
                          style: tema.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'El pedido queda por recibir: el stock sube cuando '
                      'confirmes lo que llegó, en Pedidos (Ctrl+P).',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                    if (_error case final error?)
                      Text(
                        error,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: colores.error,
                        ),
                      ),
                    BotonesCrear(
                      etiqueta: pedidos == 1
                          ? 'Guardar pedido'
                          : 'Guardar $pedidos pedidos',
                      atajo: 'Ctrl+S',
                      guardando: _guardando,
                      onCrear: () => unawaited(_registrar()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: espaciado.md,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('Pedido en blanco'),
                        ),
                        TeclaAtajo(
                          'Esc cierra',
                          color: colores.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
