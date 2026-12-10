import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/presentation/dialogo_compra.dart';
import 'package:inventario/features/devoluciones_proveedor/application/controlador_devoluciones_proveedor.dart';
import 'package:inventario/features/devoluciones_proveedor/presentation/dialogo_devolucion_proveedor.dart';
import 'package:inventario/features/incidencias/application/controlador_incidencias.dart';
import 'package:inventario/features/incidencias/domain/incidencia.dart';
import 'package:inventario/features/incidencias/domain/respuesta_proveedor.dart';
import 'package:inventario/features/incidencias/presentation/aviso_incidencia.dart';
import 'package:inventario/features/incidencias/presentation/dialogo_incidencia.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/proveedores/application/controlador_proveedores.dart';
import 'package:inventario/features/proveedores/domain/resultado_agregar_marca.dart';
import 'package:inventario/features/proveedores/domain/resultado_renombrar_marca.dart';
import 'package:inventario/features/proveedores/presentation/barra_proveedores.dart';
import 'package:inventario/features/proveedores/presentation/dialogo_agregar_marca.dart';
import 'package:inventario/features/proveedores/presentation/dialogo_proveedor.dart';
import 'package:inventario/features/proveedores/presentation/dialogo_renombrar_marca.dart';
import 'package:inventario/features/proveedores/presentation/ficha_proveedor.dart';
import 'package:inventario/features/proveedores/presentation/lista_proveedores.dart';

/// Suppliers: list on the left, the chosen one's card on the right.
class PantallaProveedores extends StatefulWidget {
  const PantallaProveedores({
    super.key,
    required this.controlador,
    required this.existencias,
    required this.compras,
    required this.incidencias,
    this.devoluciones,
    this.aBolivares,
  });

  static const _anchoMaximo = 1240.0;
  static const _anchoLista = 380.0;

  final ControladorProveedores controlador;

  /// Brands and products shown in the card come from the stock.
  final ControladorExistencias existencias;
  final ControladorCompras compras;
  final ControladorIncidencias incidencias;

  /// Ctrl+D sends goods back to the chosen supplier; optional in tests.
  final ControladorDevolucionesProveedor? devoluciones;
  final int? Function(int)? aBolivares;

  @override
  State<PantallaProveedores> createState() => _PantallaProveedoresState();
}

class _PantallaProveedoresState extends State<PantallaProveedores> {
  final _focoBusqueda = FocusNode();

  @override
  void dispose() {
    _focoBusqueda.dispose();
    super.dispose();
  }

  void _volver() => unawaited(Navigator.of(context).maybePop());

  /// Esc clears the search first, as in Productos, and then goes back.
  void _escape() {
    if (widget.controlador.busqueda.isEmpty) return _volver();
    widget.controlador.buscar('');
  }

  void _nuevo() =>
      unawaited(mostrarDialogoProveedor(context, widget.controlador));

  void _editar() {
    final proveedor = widget.controlador.elegido;
    if (proveedor == null) return;
    unawaited(
      mostrarDialogoProveedor(
        context,
        widget.controlador,
        proveedor: proveedor,
      ),
    );
  }

  /// Opens a purchase with the chosen supplier already filled in.
  void _registrarEntrada() => unawaited(
    mostrarDialogoCompra(
      context,
      compras: widget.compras,
      existencias: widget.existencias,
      proveedores: widget.controlador.nombres,
      proveedorInicial: widget.controlador.elegido?.nombre ?? '',
      aBolivares: widget.aBolivares,
    ),
  );

  void _registrarIncidencia() => unawaited(
    mostrarDialogoIncidencia(
      context,
      incidencias: widget.incidencias,
      existencias: widget.existencias,
      proveedores: widget.controlador.nombres,
      proveedorInicial: widget.controlador.elegido?.nombre ?? '',
    ),
  );

  void _devolver() {
    final devoluciones = widget.devoluciones;
    if (devoluciones == null) return;
    unawaited(
      mostrarDialogoDevolucionProveedor(
        context,
        devoluciones: devoluciones,
        existencias: widget.existencias,
        proveedores: widget.controlador.nombres,
        proveedorInicial: widget.controlador.elegido?.nombre ?? '',
        aBolivares: widget.aBolivares,
      ),
    );
  }

  /// Deshacer puts the brand back, so there is nothing to confirm.
  Future<void> _quitarMarca(String marca) async {
    final proveedor = widget.controlador.elegido;
    if (proveedor == null) return;
    final cuantos = await widget.controlador.quitarMarca(
      proveedor.nombre,
      marca,
    );
    if (cuantos == 0 || !mounted) return;
    (ScaffoldMessenger.of(context)..hideCurrentSnackBar()).showSnackBar(
      SnackBar(
        content: Text(
          cuantos == 1
              ? '$marca fuera de 1 producto'
              : '$marca fuera de $cuantos productos',
        ),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(_deshacerQuitarMarca()),
        ),
      ),
    );
  }

  Future<void> _deshacerQuitarMarca() async {
    if (await widget.controlador.deshacerQuitarMarca() || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No se pudo deshacer: algún producto cambió después'),
      ),
    );
  }

  Future<void> _agregarMarca() async {
    final proveedor = widget.controlador.elegido;
    if (proveedor == null) return;
    final resultado = await mostrarDialogoAgregarMarca(
      context,
      controlador: widget.controlador,
      proveedor: proveedor.nombre,
      productos: widget.existencias.productos,
    );
    if (resultado is! MarcaAgregada || !mounted) return;
    (ScaffoldMessenger.of(context)..hideCurrentSnackBar()).showSnackBar(
      SnackBar(
        content: const Text('Marca agregada'),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(_deshacerAgregarMarca()),
        ),
      ),
    );
  }

  Future<void> _deshacerAgregarMarca() async {
    if (await widget.controlador.deshacerAgregarMarca() || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No se pudo deshacer: el producto cambió después'),
      ),
    );
  }

  Future<void> _renombrarMarca(String marca) async {
    final proveedor = widget.controlador.elegido;
    if (proveedor == null) return;
    final resultado = await mostrarDialogoRenombrarMarca(
      context,
      controlador: widget.controlador,
      proveedor: proveedor.nombre,
      marca: marca,
    );
    if (resultado is! MarcaRenombrada || !mounted) return;
    (ScaffoldMessenger.of(context)..hideCurrentSnackBar()).showSnackBar(
      SnackBar(
        content: const Text('Marca renombrada'),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(_deshacerRenombrarMarca()),
        ),
      ),
    );
  }

  Future<void> _deshacerRenombrarMarca() async {
    if (await widget.controlador.deshacerRenombrarMarca() || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No se pudo deshacer: algún producto cambió después'),
      ),
    );
  }

  void _responder(Incidencia incidencia, RespuestaProveedor? respuesta) =>
      unawaited(
        responderIncidencia(
          ScaffoldMessenger.of(context),
          widget.incidencias,
          incidencia,
          respuesta,
        ),
      );

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.keyI, control: true):
        _registrarIncidencia,
    const SingleActivator(LogicalKeyboardKey.keyD, control: true): _devolver,
    const SingleActivator(LogicalKeyboardKey.escape): _escape,
    const SingleActivator(LogicalKeyboardKey.keyN, control: true): _nuevo,
    const SingleActivator(LogicalKeyboardKey.keyE, control: true): _editar,
    const SingleActivator(LogicalKeyboardKey.keyK, control: true):
        _focoBusqueda.requestFocus,
    const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
        widget.controlador.moverEleccion(-1),
    const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
        widget.controlador.moverEleccion(1),
    const SingleActivator(LogicalKeyboardKey.f2): _registrarEntrada,
    const SingleActivator(LogicalKeyboardKey.keyM, control: true): () =>
        unawaited(_agregarMarca()),
  };

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    return AtajosDeTeclado(
      atajos: _atajos,
      child: Scaffold(
        drawer: cajonDeLaApp(context),
        body: Column(
          children: [
            BarraProveedores(onVolver: _volver, onNuevo: _nuevo),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PantallaProveedores._anchoMaximo,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(espaciado.xl),
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        widget.controlador,
                        widget.existencias,
                        widget.incidencias,
                        widget.compras,
                      ]),
                      builder: (context, _) {
                        final elegido = widget.controlador.elegido;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: espaciado.xl,
                          children: [
                            SizedBox(
                              width: PantallaProveedores._anchoLista,
                              child: ListaProveedores(
                                controlador: widget.controlador,
                                focoBusqueda: _focoBusqueda,
                                abiertasDe: (p) =>
                                    widget.incidencias.abiertasDe(p.nombre),
                              ),
                            ),
                            Expanded(
                              child: elegido == null
                                  ? const SizedBox.shrink()
                                  : FichaProveedor(
                                      proveedor: elegido,
                                      suministros: widget.controlador
                                          .suministros(elegido),
                                      onEditar: _editar,
                                      onRegistrarEntrada: _registrarEntrada,
                                      incidencias: widget.incidencias.de(
                                        elegido.nombre,
                                      ),
                                      hoy: widget.incidencias.hoy,
                                      onRegistrarIncidencia:
                                          _registrarIncidencia,
                                      onResponder: _responder,
                                      onQuitarMarca: _quitarMarca,
                                      onAgregarMarca: () =>
                                          unawaited(_agregarMarca()),
                                      onRenombrarMarca: (marca) =>
                                          unawaited(_renombrarMarca(marca)),
                                      onDevolver: widget.devoluciones == null
                                          ? null
                                          : _devolver,
                                      deuda: widget.compras.deudaDe(
                                        elegido.nombre,
                                      ),
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
