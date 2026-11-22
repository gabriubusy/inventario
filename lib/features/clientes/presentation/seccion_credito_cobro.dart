import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/presentation/dialogo_cliente.dart';
import 'package:inventario/features/clientes/presentation/fila_cliente_elegible.dart';

/// "A crédito" in the payment window: who owes it and until when. The
/// initial payment is typed in the window's own fields.
class SeccionCreditoCobro extends StatefulWidget {
  const SeccionCreditoCobro({
    super.key,
    required this.clientes,
    required this.queda,
    required this.cliente,
    required this.onCliente,
    required this.dias,
    required this.onDias,
    required this.onListo,
  });

  static const diasPorDefecto = 15;
  static const _filas = 4;
  static const _anchoDias = 160.0;

  final ControladorClientes clientes;

  /// What would be left owing, in dollar hundredths.
  final int queda;
  final Cliente? cliente;
  final ValueChanged<Cliente?> onCliente;
  final int dias;
  final ValueChanged<int> onDias;

  /// A customer was chosen: the window moves on to the initial payment.
  final VoidCallback onListo;

  @override
  State<SeccionCreditoCobro> createState() => _SeccionCreditoCobroState();
}

class _SeccionCreditoCobroState extends State<SeccionCreditoCobro> {
  final _busqueda = TextEditingController();
  late final _dias = TextEditingController(text: '${widget.dias}');
  final _focoBusqueda = FocusNode();

  @override
  void initState() {
    super.initState();
    // Autofocus would lose to the amount field, which already has the focus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focoBusqueda.requestFocus();
    });
  }

  @override
  void dispose() {
    _busqueda.dispose();
    _dias.dispose();
    _focoBusqueda.dispose();
    super.dispose();
  }

  List<Cliente> get _coincidencias {
    final clave = normalizarParaBusqueda(_busqueda.text);
    return [
      for (final c in widget.clientes.todos)
        if (clave.isEmpty || normalizarParaBusqueda(c.nombre).contains(clave))
          c,
    ].take(SeccionCreditoCobro._filas).toList();
  }

  void _elegir(Cliente cliente) {
    widget.onCliente(cliente);
    widget.onListo();
  }

  Future<void> _nuevo() async {
    final creado = await mostrarDialogoCliente(
      context,
      widget.clientes,
      nombreInicial: _busqueda.text.trim(),
    );
    if (creado != null && mounted) _elegir(creado);
  }

  void _enter() {
    final lista = _coincidencias;
    if (lista.isNotEmpty) return _elegir(lista.first);
    if (_busqueda.text.trim().isNotEmpty) unawaited(_nuevo());
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final elegido = widget.cliente;
    final hoy = widget.clientes.hoy;
    final vence = hoy.add(Duration(days: widget.dias));
    final vencido = elegido == null ? 0 : widget.clientes.vencidoDe(elegido.id);
    return AtajosDeTeclado(
      atajos: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            unawaited(_nuevo()),
      },
      child: ListenableBuilder(
        listenable: widget.clientes,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.md,
          children: [
            TextField(
              controller: _busqueda,
              focusNode: _focoBusqueda,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _enter(),
              decoration: InputDecoration(
                labelText: 'Cliente',
                hintText: 'Buscar por nombre · Enter elige',
                prefixIcon: const Icon(Icons.search),
                suffix: TeclaAtajo(
                  'Ctrl+N nuevo',
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final cliente in _coincidencias)
              FilaClienteElegible(
                cliente: cliente,
                debe: widget.clientes.deudaDe(cliente.id),
                vencido: widget.clientes.vencidoDe(cliente.id),
                elegido: cliente.id == elegido?.id,
                onElegir: () => _elegir(cliente),
              ),
            if (_coincidencias.isEmpty)
              Text(
                'Ningún cliente se llama así: Enter o Ctrl+N lo crea.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            Row(
              spacing: espaciado.md,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: SeccionCreditoCobro._anchoDias,
                  child: TextField(
                    controller: _dias,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (texto) =>
                        widget.onDias(int.tryParse(texto) ?? 0),
                    decoration: const InputDecoration(
                      labelText: 'Vence en (días)',
                    ),
                  ),
                ),
                Text(
                  'vence ${formatearFechaCorta(vence, hoy)}',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (elegido != null && vencido > 0)
              Text(
                'Este cliente ya tiene ${formatearDolares(vencido)} vencidos. '
                'Quedaría debiendo '
                '${formatearDolares(widget.clientes.deudaDe(elegido.id) + widget.queda)}.',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: context.coloresEstado.textoBajo,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
