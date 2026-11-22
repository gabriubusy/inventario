import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/telefono.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/datos_cliente.dart';
import 'package:inventario/features/clientes/domain/resultado_guardar_cliente.dart';

/// Opens the window to create a customer, or to edit [cliente] if given.
/// Returns the saved customer; null when closed without saving.
Future<Cliente?> mostrarDialogoCliente(
  BuildContext context,
  ControladorClientes controlador, {
  Cliente? cliente,
  String nombreInicial = '',
}) => showDialog<Cliente>(
  context: context,
  builder: (_) => DialogoCliente(
    controlador: controlador,
    cliente: cliente,
    nombreInicial: nombreInicial,
  ),
);

class DialogoCliente extends StatefulWidget {
  const DialogoCliente({
    super.key,
    required this.controlador,
    this.cliente,
    this.nombreInicial = '',
  });

  static const _ancho = 520.0;

  final ControladorClientes controlador;

  /// Null when creating a new one.
  final Cliente? cliente;

  /// Typed in the sale's search box before choosing "Cliente nuevo".
  final String nombreInicial;

  @override
  State<DialogoCliente> createState() => _DialogoClienteState();
}

class _DialogoClienteState extends State<DialogoCliente> {
  final _formulario = GlobalKey<FormState>();
  final _campoNombre = GlobalKey<FormFieldState<String>>();
  late final _nombre = TextEditingController(
    text: widget.cliente?.nombre ?? widget.nombreInicial,
  );
  late final _telefono = TextEditingController(text: widget.cliente?.telefono);
  late final _nota = TextEditingController(text: widget.cliente?.nota);
  final _focoNombre = FocusNode();
  var _guardando = false;
  var _repetido = false;

  bool get _editando => widget.cliente != null;

  @override
  void dispose() {
    for (final c in [_nombre, _telefono, _nota]) {
      c.dispose();
    }
    _focoNombre.dispose();
    super.dispose();
  }

  String? _validarNombre(String? texto) {
    if (texto == null || texto.trim().isEmpty) return 'Escribe el nombre';
    if (_repetido) return 'Ya existe un cliente con ese nombre';
    return null;
  }

  /// Empty is fine; a number is only kept if it can be dialled.
  String? _validarTelefono(String? texto) {
    final escrito = texto?.trim() ?? '';
    if (escrito.isEmpty || telefonoValido(escrito)) return null;
    return 'Ej.: 0414-000.00.00';
  }

  Future<void> _guardar() async {
    if (_guardando || !(_formulario.currentState?.validate() ?? false)) return;
    setState(() => _guardando = true);
    final navegador = Navigator.of(context);
    final datos = DatosCliente(
      nombre: _nombre.text.trim(),
      telefono: _telefono.text.trim(),
      nota: _nota.text.trim(),
    );
    final anterior = widget.cliente;
    final resultado = anterior == null
        ? await widget.controlador.crear(datos)
        : await widget.controlador.actualizar(anterior.id, datos);
    if (!mounted) return;
    setState(() => _guardando = false);
    switch (resultado) {
      case ClienteGuardado(:final cliente):
        navegador.pop(cliente);
      case NombreClienteRepetido():
        _repetido = true;
        _campoNombre.currentState?.validate();
        _focoNombre.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.all(espaciado.xl),
      child: AtajosDeTeclado(
        atajos: {
          // Ctrl+S saves in every window of the app.
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
              unawaited(_guardar()),
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: DialogoCliente._ancho),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(espaciado.xl),
            child: Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: espaciado.lg,
                children: [
                  EncabezadoDialogo(
                    titulo: _editando ? 'Editar cliente' : 'Nuevo cliente',
                    icono: Icons.person_outline,
                  ),
                  TextFormField(
                    key: _campoNombre,
                    controller: _nombre,
                    focusNode: _focoNombre,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    validator: _validarNombre,
                    onChanged: (_) {
                      if (!_repetido) return;
                      _repetido = false;
                      _campoNombre.currentState?.validate();
                    },
                  ),
                  TextFormField(
                    controller: _telefono,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono (opcional)',
                      hintText: '0414-000.00.00',
                    ),
                    validator: _validarTelefono,
                  ),
                  TextFormField(
                    controller: _nota,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Nota (opcional)',
                      hintText: 'Dónde queda, cuándo suele pagar…',
                    ),
                    onFieldSubmitted: (_) => unawaited(_guardar()),
                  ),
                  BotonesCrear(
                    etiqueta: _editando ? 'Guardar' : 'Crear',
                    atajo: 'Ctrl+S',
                    guardando: _guardando,
                    onCrear: () => unawaited(_guardar()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
