import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/boveda/application/controlador_acceso_boveda.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/application/estado_acceso_boveda.dart';
import 'package:inventario/features/boveda/domain/filtro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/boveda/presentation/abrir_boveda.dart';
import 'package:inventario/features/boveda/presentation/contenido_boveda.dart';
import 'package:inventario/features/boveda/presentation/dialogo_cerrar_boveda.dart';
import 'package:inventario/features/boveda/presentation/dialogo_movimiento_boveda.dart';
import 'package:inventario/features/boveda/presentation/panel_clave_boveda.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';

/// The vault: every movement of money apart from sales, behind its own
/// password. It locks again as soon as the screen is left.
class PantallaBoveda extends StatefulWidget {
  const PantallaBoveda({
    super.key,
    required this.acceso,
    required this.boveda,
    this.onPagarProveedor,
    this.recuperacion,
  });

  static const _anchoMaximo = 1240.0;

  final ControladorAccesoBoveda acceso;
  final ControladorBoveda boveda;

  /// Opens the accounts payable; what is paid there lands in the vault.
  final VoidCallback? onPagarProveedor;

  /// Recovering a forgotten vault password by email; optional in tests.
  final ControladorRecuperacion? recuperacion;

  @override
  State<PantallaBoveda> createState() => _PantallaBovedaState();
}

class _PantallaBovedaState extends State<PantallaBoveda> {
  var _filtro = FiltroBoveda.todos;

  @override
  void initState() {
    super.initState();
    if (widget.acceso.estado is AccesoBovedaSinLeer) {
      unawaited(widget.acceso.cargar());
    }
    unawaited(widget.boveda.cargar());
  }

  @override
  void dispose() {
    widget.acceso.bloquear();
    super.dispose();
  }

  void _mover(TipoRegistroBoveda tipo) {
    if (widget.boveda.abierto == null) return;
    unawaited(
      mostrarDialogoMovimientoBoveda(
        context,
        boveda: widget.boveda,
        tipo: tipo,
      ),
    );
  }

  void _cerrar() {
    if (widget.boveda.abierto == null) return;
    unawaited(mostrarDialogoCerrarBoveda(context, boveda: widget.boveda));
  }

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.escape): () =>
        unawaited(Navigator.of(context).maybePop()),
    if (widget.acceso.estado is BovedaDesbloqueada) ...{
      const SingleActivator(LogicalKeyboardKey.keyL, control: true):
          widget.acceso.bloquear,
      const SingleActivator(LogicalKeyboardKey.keyA, alt: true): () =>
          _mover(TipoRegistroBoveda.agregar),
      const SingleActivator(LogicalKeyboardKey.keyQ, alt: true): () =>
          _mover(TipoRegistroBoveda.quitar),
      const SingleActivator(LogicalKeyboardKey.keyN, alt: true): () =>
          _mover(TipoRegistroBoveda.nomina),
      const SingleActivator(LogicalKeyboardKey.keyP, alt: true):
          ?widget.onPagarProveedor,
      const SingleActivator(LogicalKeyboardKey.keyS, control: true): _cerrar,
    },
  };

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    final colores = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.acceso, widget.boveda]),
      builder: (context, _) {
        final abierto = widget.boveda.abierto;
        final dentro = widget.acceso.estado is BovedaDesbloqueada;
        return AtajosDeTeclado(
          atajos: _atajos,
          child: Scaffold(
            drawer: cajonDeLaApp(context),
            appBar: AppBar(
              leading: const MenuYVolver(),
              leadingWidth: MenuYVolver.ancho,
              title: const Text('Bóveda'),
              actions: [
                if (dentro && abierto != null) ...[
                  OutlinedButton(
                    onPressed: () => _mover(TipoRegistroBoveda.quitar),
                    child: _Accion(
                      'Quitar dinero',
                      'Alt+Q',
                      colores.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(width: espaciado.sm),
                  OutlinedButton(
                    onPressed: () => _mover(TipoRegistroBoveda.nomina),
                    child: _Accion(
                      'Pagar nómina',
                      'Alt+N',
                      colores.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(width: espaciado.sm),
                  if (widget.onPagarProveedor case final pagar?) ...[
                    OutlinedButton(
                      onPressed: pagar,
                      child: _Accion(
                        'Pagar proveedor',
                        'Alt+P',
                        colores.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(width: espaciado.sm),
                  ],
                  FilledButton(
                    onPressed: () => _mover(TipoRegistroBoveda.agregar),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    child: _Accion(
                      'Agregar dinero',
                      'Alt+A',
                      colores.onPrimary,
                    ),
                  ),
                ],
                SizedBox(width: espaciado.xl),
              ],
            ),
            body: switch (widget.acceso.estado) {
              AccesoBovedaSinLeer() => const Center(
                child: CircularProgressIndicator(),
              ),
              BovedaSinClave() ||
              BovedaBloqueada() ||
              BovedaVerificando() => Center(
                child: PanelClaveBoveda(
                  acceso: widget.acceso,
                  recuperacion: widget.recuperacion,
                ),
              ),
              BovedaDesbloqueada() => Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PantallaBoveda._anchoMaximo,
                  ),
                  child: ListView(
                    padding: EdgeInsets.all(espaciado.xl),
                    children: [
                      if (abierto == null)
                        AbrirBoveda(
                          sugerido: widget.boveda.ultimoContado,
                          onAbrir: (fondo) =>
                              unawaited(widget.boveda.abrir(fondo)),
                        )
                      else
                        ContenidoBoveda(
                          boveda: widget.boveda,
                          periodo: abierto,
                          filtro: _filtro,
                          onFiltrar: (f) => setState(() => _filtro = f),
                          onCerrar: _cerrar,
                        ),
                    ],
                  ),
                ),
              ),
            },
          ),
        );
      },
    );
  }
}

class _Accion extends StatelessWidget {
  const _Accion(this.texto, this.atajo, this.colorAtajo);

  final String texto;
  final String atajo;
  final Color colorAtajo;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: context.espaciado.sm,
    children: [
      Text(texto),
      TeclaAtajo(atajo, color: colorAtajo),
    ],
  );
}
