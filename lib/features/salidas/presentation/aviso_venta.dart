import 'dart:async';

import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recibos/presentation/aviso_recibo.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';
import 'package:inventario/features/salidas/domain/resumen_cobro.dart';
import 'package:inventario/features/salidas/domain/venta.dart';
import 'package:inventario/features/salidas/presentation/aviso_salida.dart';

/// "Venta registrada · $ 53,27 · vuelto $ 6,73" with Deshacer, and the
/// receipt button when [recibos] is given (Alt+I does the same later).
void mostrarVentaCobrada(
  ScaffoldMessengerState mensajero,
  ControladorSalidas salidas,
  Venta venta, {
  ControladorRecibos? recibos,
}) {
  final tasa = venta.tasa;
  final cobro = tasa == null
      ? null
      : ResumenCobro(total: venta.total, pagos: venta.pagos, tasa: tasa);
  final vuelto = cobro?.vuelto ?? 0;
  final texto = Text(
    [
      'Venta registrada',
      formatearDolares(venta.total),
      if (vuelto > 0)
        'vuelto ${formatearDolares(vuelto)} o '
            '${formatearBolivares(cobro!.vueltoEnBolivares)}',
    ].join(' · '),
  );
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: recibos == null
            ? texto
            : Row(
                children: [
                  Flexible(child: texto),
                  _BotonRecibo(mensajero: mensajero, recibos: recibos),
                ],
              ),
        persist: false,
        action: SnackBarAction(
          label: 'Deshacer (Ctrl+Z)',
          onPressed: () => unawaited(deshacerSalida(mensajero, salidas)),
        ),
      ),
    );
}

class _BotonRecibo extends StatelessWidget {
  const _BotonRecibo({required this.mensajero, required this.recibos});

  final ScaffoldMessengerState mensajero;
  final ControladorRecibos recibos;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(left: context.espaciado.lg),
      child: TextButton(
        onPressed: () => unawaited(
          recibos.imprimirUltima().then((r) => avisarRecibo(mensajero, r)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: context.espaciado.sm,
          children: [
            Text(
              'Imprimir recibo',
              style: TextStyle(color: colores.inversePrimary),
            ),
            TeclaAtajo('Alt+I', color: colores.onInverseSurface),
          ],
        ),
      ),
    );
  }
}
