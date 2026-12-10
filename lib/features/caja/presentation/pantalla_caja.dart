import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/caja/presentation/abrir_caja.dart';
import 'package:inventario/features/caja/presentation/dialogo_cerrar_caja.dart';
import 'package:inventario/features/caja/presentation/lista_movimientos_caja.dart';
import 'package:inventario/features/caja/presentation/resumen_cierre_caja.dart';
import 'package:inventario/features/caja/presentation/saldos_caja.dart';
import 'package:inventario/features/movimientos/presentation/textos_movimiento.dart';

/// F11: what there should be of each way of paying, every money movement
/// of the day, and the close-out (Ctrl+S).
class PantallaCaja extends StatefulWidget {
  const PantallaCaja({super.key, required this.caja});

  static const _anchoMaximo = 1240.0;
  static const _anchoSaldos = 400.0;

  final ControladorCaja caja;

  @override
  State<PantallaCaja> createState() => _PantallaCajaState();
}

class _PantallaCajaState extends State<PantallaCaja> {
  @override
  void initState() {
    super.initState();
    // Sales are read again so the till shows the latest ones.
    unawaited(widget.caja.cargar());
  }

  void _cerrar() {
    if (widget.caja.abierta == null) return;
    unawaited(mostrarDialogoCerrarCaja(context, caja: widget.caja));
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final espaciado = context.espaciado;
    return AtajosDeTeclado(
      atajos: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            unawaited(Navigator.of(context).maybePop()),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _cerrar,
      },
      child: ListenableBuilder(
        listenable: widget.caja,
        builder: (context, _) {
          final abierta = widget.caja.abierta;
          return Scaffold(
            drawer: cajonDeLaApp(context),
            appBar: AppBar(
              leading: const MenuYVolver(),
              leadingWidth: MenuYVolver.ancho,
              title: Text(
                abierta == null
                    ? 'Caja cerrada'
                    : 'Caja · abierta desde las ${textoHora(abierta.abierta)}',
              ),
              actions: [
                if (abierta != null)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: espaciado.md),
                    child: FilledButton(
                      onPressed: _cerrar,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      child: Row(
                        spacing: espaciado.sm,
                        children: [
                          const Text('Cerrar caja'),
                          TeclaAtajo('Ctrl+S', color: colores.onPrimary),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            body: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PantallaCaja._anchoMaximo,
                ),
                child: ListView(
                  padding: EdgeInsets.all(espaciado.xl),
                  children: [
                    if (abierta == null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: espaciado.xl,
                        children: [
                          if (widget.caja.ultimaCerrada case final ultima?)
                            ResumenCierreCaja(
                              cerrada: ultima,
                              esperado: widget.caja.saldosDe(ultima),
                              movimientos: widget.caja.movimientosDe(ultima),
                              hoy: widget.caja.hoy,
                            ),
                          AbrirCaja(
                            onAbrir: ({required dolares, required bolivares}) =>
                                unawaited(
                                  widget.caja.abrir(
                                    fondoDolares: dolares,
                                    fondoBolivares: bolivares,
                                  ),
                                ),
                          ),
                        ],
                      )
                    else
                      Builder(
                        builder: (context) {
                          final movimientos = widget.caja.movimientosDe(
                            abierta,
                          );
                          final saldos = saldosDeCaja(movimientos);
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: espaciado.xl,
                            children: [
                              SizedBox(
                                width: PantallaCaja._anchoSaldos,
                                child: SaldosCaja(
                                  saldos: saldos,
                                  total: totalEnDolares(
                                    saldos,
                                    widget.caja.tasaDeHoy,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: ListaMovimientosCaja(
                                  movimientos: [
                                    for (final m in movimientos)
                                      if (m.tipo.esDeVentas) m,
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
