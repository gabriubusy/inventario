import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/entradas/presentation/buscador_producto_entrada.dart';
import 'package:inventario/features/entradas/presentation/producto_elegido.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/proveedores/application/controlador_proveedores.dart';
import 'package:inventario/features/proveedores/domain/resultado_agregar_marca.dart';

/// Ctrl+M from a supplier's card: a new, empty brand lot on a product this
/// supplier does not yet bring it for.
Future<ResultadoAgregarMarca?> mostrarDialogoAgregarMarca(
  BuildContext context, {
  required ControladorProveedores controlador,
  required String proveedor,
  required List<Producto> productos,
}) => showDialog<ResultadoAgregarMarca>(
  context: context,
  builder: (_) => DialogoAgregarMarca(
    controlador: controlador,
    proveedor: proveedor,
    productos: productos,
  ),
);

class DialogoAgregarMarca extends StatefulWidget {
  const DialogoAgregarMarca({
    super.key,
    required this.controlador,
    required this.proveedor,
    required this.productos,
  });

  static const _ancho = 520.0;

  final ControladorProveedores controlador;
  final String proveedor;
  final List<Producto> productos;

  @override
  State<DialogoAgregarMarca> createState() => _DialogoAgregarMarcaState();
}

class _DialogoAgregarMarcaState extends State<DialogoAgregarMarca> {
  final _formulario = GlobalKey<FormState>();
  final _busqueda = TextEditingController();
  final _marca = TextEditingController();
  final _focoBusqueda = FocusNode();
  final _focoMarca = FocusNode();
  Producto? _producto;
  var _guardando = false;
  String? _error;

  @override
  void dispose() {
    _busqueda.dispose();
    _marca.dispose();
    _focoBusqueda.dispose();
    _focoMarca.dispose();
    super.dispose();
  }

  void _elegirProducto(Producto producto) {
    setState(() {
      _producto = producto;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focoMarca.requestFocus();
    });
  }

  void _cambiarProducto() {
    setState(() {
      _producto = null;
      _error = null;
    });
    _busqueda.clear();
  }

  Future<void> _guardar() async {
    final producto = _producto;
    if (producto == null ||
        !(_formulario.currentState?.validate() ?? false) ||
        _guardando) {
      return;
    }
    setState(() => _guardando = true);
    final navegador = Navigator.of(context);
    final resultado = await widget.controlador.agregarMarca(
      widget.proveedor,
      producto.id,
      _marca.text.trim(),
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    switch (resultado) {
      case MarcaAgregada():
        navegador.pop(resultado);
      case MarcaYaExiste():
        setState(
          () => _error =
              '${producto.nombre} ya tiene una marca de '
              '${widget.proveedor} con ese nombre',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final producto = _producto;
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
            maxWidth: DialogoAgregarMarca._ancho,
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
                  EncabezadoDialogo(
                    titulo: 'Agregar marca de ${widget.proveedor}',
                    icono: Icons.sell_outlined,
                  ),
                  Text(
                    'Elige el producto y escribe el nombre de la marca; '
                    'empieza sin existencias. Se completa con un pedido '
                    '(F2) o editando el producto (F4).',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: colores.onSurfaceVariant,
                    ),
                  ),
                  if (producto == null)
                    BuscadorProductoEntrada(
                      productos: widget.productos,
                      controller: _busqueda,
                      focusNode: _focoBusqueda,
                      onElegir: _elegirProducto,
                      validator: (_) =>
                          _producto == null ? 'Elige un producto' : null,
                    )
                  else
                    ProductoElegido(
                      producto: producto,
                      onCambiar: _cambiarProducto,
                    ),
                  TextFormField(
                    controller: _marca,
                    focusNode: _focoMarca,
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
                        color: colores.error,
                      ),
                    ),
                  BotonesCrear(
                    etiqueta: 'Agregar marca',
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
