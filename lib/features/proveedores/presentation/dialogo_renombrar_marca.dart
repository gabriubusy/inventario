import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/proveedores/application/controlador_proveedores.dart';
import 'package:inventario/features/proveedores/domain/resultado_renombrar_marca.dart';

/// The pencil on a brand chip: renames it across every product of this
/// supplier that carries it.
Future<ResultadoRenombrarMarca?> mostrarDialogoRenombrarMarca(
  BuildContext context, {
  required ControladorProveedores controlador,
  required String proveedor,
  required String marca,
}) => showDialog<ResultadoRenombrarMarca>(
  context: context,
  builder: (_) => DialogoRenombrarMarca(
    controlador: controlador,
    proveedor: proveedor,
    marca: marca,
  ),
);

class DialogoRenombrarMarca extends StatefulWidget {
  const DialogoRenombrarMarca({
    super.key,
    required this.controlador,
    required this.proveedor,
    required this.marca,
  });

  static const _ancho = 440.0;

  final ControladorProveedores controlador;
  final String proveedor;
  final String marca;

  @override
  State<DialogoRenombrarMarca> createState() => _DialogoRenombrarMarcaState();
}

class _DialogoRenombrarMarcaState extends State<DialogoRenombrarMarca> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.marca);
  var _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_formulario.currentState?.validate() ?? false) || _guardando) {
      return;
    }
    setState(() => _guardando = true);
    final navegador = Navigator.of(context);
    final resultado = await widget.controlador.renombrarMarca(
      widget.proveedor,
      widget.marca,
      _nombre.text.trim(),
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    switch (resultado) {
      case MarcaRenombrada():
        navegador.pop(resultado);
      case RenombreMarcaChoca():
        setState(
          () => _error =
              '${widget.proveedor} ya trae otra marca con ese '
              'nombre',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final error = _error;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.all(espaciado.xl),
      child: AtajosDeTeclado(
        atajos: {
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
              unawaited(_guardar()),
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DialogoRenombrarMarca._ancho,
          ),
          child: Padding(
            padding: EdgeInsets.all(espaciado.xl),
            child: Form(
              key: _formulario,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: espaciado.lg,
                children: [
                  const EncabezadoDialogo(
                    titulo: 'Renombrar marca',
                    icono: Icons.drive_file_rename_outline,
                  ),
                  Text(
                    'Cambia el nombre en todos los productos de '
                    '${widget.proveedor} que la traen.',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextFormField(
                    controller: _nombre,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Marca'),
                    validator: (texto) =>
                        (texto ?? '').trim().isEmpty ? 'Falta' : null,
                    onFieldSubmitted: (_) => unawaited(_guardar()),
                  ),
                  if (error != null)
                    Text(
                      error,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.error,
                      ),
                    ),
                  BotonesCrear(
                    etiqueta: 'Guardar',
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
