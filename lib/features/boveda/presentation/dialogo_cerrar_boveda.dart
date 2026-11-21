import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/numeros.dart';
import 'package:inventario/core/textos_dinero.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/presentation/aviso_boveda.dart';

Future<void> mostrarDialogoCerrarBoveda(
  BuildContext context, {
  required ControladorBoveda boveda,
}) => showDialog<void>(
  context: context,
  builder: (_) => DialogoCerrarBoveda(boveda: boveda),
);

/// Count what there is of each way of paying; the difference shows itself.
class DialogoCerrarBoveda extends StatefulWidget {
  const DialogoCerrarBoveda({super.key, required this.boveda});

  static const _ancho = 720.0;

  final ControladorBoveda boveda;

  @override
  State<DialogoCerrarBoveda> createState() => _DialogoCerrarBovedaState();
}

class _DialogoCerrarBovedaState extends State<DialogoCerrarBoveda> {
  late final Map<MedioPago, int> _esperado = switch (widget.boveda.abierto) {
    final periodo? => widget.boveda.saldosDe(periodo),
    null => const {},
  };
  // Empty, not prefilled with what should be there: closing must mean
  // the money was really counted.
  late final _contado = {
    for (final medio in _esperado.keys)
      medio: TextEditingController()..addListener(() => setState(() {})),
  };
  final _nota = TextEditingController();
  var _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _contado.values) {
      c.dispose();
    }
    _nota.dispose();
    super.dispose();
  }

  /// Null while that way was not counted yet.
  int? _leer(MedioPago medio) =>
      parseDecimal(_contado[medio]!.text, decimales: decimalesDinero);

  Future<void> _cerrar() async {
    if (_guardando) return;
    if (_esperado.keys.any((m) => _leer(m) == null)) {
      setState(
        () => _error =
            'Cuenta y escribe cada forma de pago (si no hay nada, escribe 0)',
      );
      return;
    }
    setState(() => _guardando = true);
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    await widget.boveda.cerrar({
      for (final medio in _esperado.keys) medio: _leer(medio)!,
    }, nota: _nota.text.trim());
    if (!mounted) return;
    navegador.pop();
    mostrarBovedaCerrada(mensajero, widget.boveda);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final alertas = context.coloresEstado;
    final espaciado = context.espaciado;
    const cifras = [FontFeature.tabularFigures()];
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.all(espaciado.xl),
      child: AtajosDeTeclado(
        atajos: {
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
              unawaited(_cerrar()),
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DialogoCerrarBoveda._ancho,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(espaciado.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.lg,
              children: [
                const EncabezadoDialogo(
                  titulo: 'Cerrar bóveda',
                  icono: Icons.lock_clock_outlined,
                ),
                Text(
                  'Cuenta lo que hay de cada forma de pago y escríbelo; al '
                  'lado verás si cuadra con lo que debería haber.',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colores.onSurfaceVariant,
                  ),
                ),
                for (final MapEntry(key: medio, value: esperado)
                    in _esperado.entries)
                  Row(
                    spacing: espaciado.md,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          medio.etiqueta,
                          style: tema.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Debería: ${textoEnMoneda(esperado, medio.moneda)}',
                          textAlign: TextAlign.right,
                          style: tema.textTheme.bodyMedium?.copyWith(
                            fontFeatures: cifras,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _contado[medio],
                          autofocus: medio == _esperado.keys.first,
                          textAlign: TextAlign.right,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp('[0-9.,-]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Contado',
                            isDense: true,
                            prefixText: medio.moneda == Moneda.dolares
                                ? r'$ '
                                : 'Bs ',
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Builder(
                          builder: (context) {
                            final contado = _leer(medio);
                            if (contado == null) {
                              return Text(
                                'Sin contar',
                                textAlign: TextAlign.right,
                                style: tema.textTheme.bodyMedium?.copyWith(
                                  color: colores.onSurfaceVariant,
                                ),
                              );
                            }
                            final diferencia = contado - esperado;
                            return Text(
                              diferencia == 0
                                  ? 'Cuadra'
                                  : diferencia < 0
                                  ? 'Faltan ${textoEnMoneda(-diferencia, medio.moneda)}'
                                  : 'Sobran ${textoEnMoneda(diferencia, medio.moneda)}',
                              textAlign: TextAlign.right,
                              style: tema.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontFeatures: cifras,
                                color: diferencia == 0
                                    ? colores.tertiary
                                    : alertas.textoAgotado,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                if (_esperado.isEmpty)
                  Text(
                    'No se movió dinero en esta bóveda.',
                    style: tema.textTheme.bodyMedium,
                  ),
                TextField(
                  controller: _nota,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nota del cierre (opcional)',
                  ),
                  onSubmitted: (_) => unawaited(_cerrar()),
                ),
                if (_error case final error?)
                  Text(
                    error,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: colores.error,
                    ),
                  ),
                BotonesCrear(
                  etiqueta: 'Cerrar bóveda',
                  atajo: 'Ctrl+S',
                  guardando: _guardando,
                  onCrear: () => unawaited(_cerrar()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
