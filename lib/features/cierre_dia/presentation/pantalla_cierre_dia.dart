import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/caja/presentation/dialogo_cerrar_caja.dart';
import 'package:inventario/features/cierre_dia/application/controlador_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/application/reporte_del_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/presentation/lista_cierre.dart';
import 'package:inventario/features/cierre_dia/presentation/panel_para_cerrar.dart';
import 'package:inventario/features/reportes/domain/exportador_reportes.dart';

/// "Cómo terminó el día": the day in one list with a light per line and
/// what is left to close. Pending things warn but never stop the close.
class PantallaCierreDia extends StatefulWidget {
  const PantallaCierreDia({
    super.key,
    required this.cierre,
    this.exportador,
    this.onCaja,
    this.onBoveda,
    this.onPedidos,
    this.onCuentas,
    this.onProductos,
    this.onIncidencias,
    this.onRespaldar,
  });

  static const _anchoMaximo = 1240.0;
  static const _anchoPanel = 320.0;

  final ControladorCierreDia cierre;

  /// Prints the summary (Ctrl+P); no button without it.
  final ExportadorReportes? exportador;

  /// Opens the till (F11), where a closing difference can be looked into.
  final VoidCallback? onCaja;
  final VoidCallback? onBoveda;
  final VoidCallback? onPedidos;
  final VoidCallback? onCuentas;

  /// Expiring and low stock both live in Productos.
  final VoidCallback? onProductos;
  final VoidCallback? onIncidencias;
  final VoidCallback? onRespaldar;

  @override
  State<PantallaCierreDia> createState() => _PantallaCierreDiaState();
}

class _PantallaCierreDiaState extends State<PantallaCierreDia> {
  static const _teclasNumeradas = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  @override
  void initState() {
    super.initState();
    unawaited(widget.cierre.cargar());
  }

  void _cerrarElDia() {
    if (widget.cierre.caja.abierta == null) return;
    unawaited(mostrarDialogoCerrarCaja(context, caja: widget.cierre.caja));
  }

  Future<void> _imprimir() async {
    final exportador = widget.exportador;
    if (exportador == null) return;
    final mensajero = ScaffoldMessenger.of(context);
    final listo = await exportador.pdf(
      reporteDelCierre(widget.cierre.resumen),
      subtitulo: formatearFechaLarga(widget.cierre.movimientos.hoy),
    );
    if (!listo) return;
    mensajero.showSnackBar(
      const SnackBar(content: Text('PDF guardado o impreso · Cierre del día')),
    );
  }

  /// Only what can really be done from here has a button.
  Map<AccionCierre, VoidCallback> get _acciones => {
    if (widget.cierre.caja.abierta != null)
      AccionCierre.contarCaja: _cerrarElDia,
    AccionCierre.verCaja: ?widget.onCaja,
    AccionCierre.abrirBoveda: ?widget.onBoveda,
    AccionCierre.verPedidos: ?widget.onPedidos,
    AccionCierre.verCuentas: ?widget.onCuentas,
    AccionCierre.verVencimientos: ?widget.onProductos,
    AccionCierre.verReposicion: ?widget.onProductos,
    AccionCierre.verIncidencias: ?widget.onIncidencias,
    AccionCierre.respaldar: ?widget.onRespaldar,
  };

  Map<ShortcutActivator, VoidCallback> _atajos() {
    final acciones = _acciones;
    final numeradas = [
      for (final f in widget.cierre.resumen.conAccion) ?acciones[f.accion],
    ];
    return {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          unawaited(Navigator.of(context).maybePop()),
      const SingleActivator(LogicalKeyboardKey.keyS, control: true):
          _cerrarElDia,
      if (widget.exportador != null)
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): () =>
            unawaited(_imprimir()),
      for (final (i, accion) in numeradas.take(_teclasNumeradas.length).indexed)
        SingleActivator(_teclasNumeradas[i], alt: true): accion,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return ListenableBuilder(
      listenable: widget.cierre,
      builder: (context, _) {
        final resumen = widget.cierre.resumen;
        return AtajosDeTeclado(
          atajos: _atajos(),
          child: Scaffold(
            drawer: cajonDeLaApp(context),
            appBar: AppBar(
              leading: const MenuYVolver(),
              leadingWidth: MenuYVolver.ancho,
              title: Row(
                spacing: espaciado.md,
                children: [
                  const Text('Cómo terminó el día'),
                  Text(
                    formatearFechaLarga(widget.cierre.movimientos.hoy)
                        .toLowerCase(),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: colores.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                if (widget.exportador != null)
                  OutlinedButton(
                    onPressed: () => unawaited(_imprimir()),
                    child: Row(
                      spacing: espaciado.sm,
                      children: [
                        const Text('Imprimir resumen'),
                        TeclaAtajo('Ctrl+P', color: colores.onSurfaceVariant),
                      ],
                    ),
                  ),
                SizedBox(width: espaciado.xl),
              ],
            ),
            body: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PantallaCierreDia._anchoMaximo,
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(espaciado.xl),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: espaciado.xl,
                    children: [
                      Expanded(
                        child: ListaCierre(
                          resumen: resumen,
                          acciones: _acciones,
                        ),
                      ),
                      SizedBox(
                        width: PantallaCierreDia._anchoPanel,
                        child: PanelParaCerrar(
                          resumen: resumen,
                          onCerrar: widget.cierre.caja.abierta == null
                              ? null
                              : _cerrarElDia,
                          onBoveda: widget.onBoveda,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
