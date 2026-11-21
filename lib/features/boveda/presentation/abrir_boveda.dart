import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/botones_crear.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/numeros.dart';

/// What there is of each way of paying when the vault starts counting.
/// Comes filled with what the last closing counted; empty means none.
class AbrirBoveda extends StatefulWidget {
  const AbrirBoveda({
    super.key,
    required this.onAbrir,
    this.sugerido = const {},
  });

  final void Function(Map<MedioPago, int> fondo) onAbrir;

  /// The last closing's count, to start from.
  final Map<MedioPago, int> sugerido;

  @override
  State<AbrirBoveda> createState() => _AbrirBovedaState();
}

class _AbrirBovedaState extends State<AbrirBoveda> {
  late final _campos = {
    for (final medio in MedioPago.values)
      medio: TextEditingController(
        text: switch (widget.sugerido[medio]) {
          final monto? when monto != 0 => formatDecimal(
            monto,
            decimales: decimalesDinero,
          ),
          _ => '',
        },
      ),
  };

  @override
  void dispose() {
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _abrir() => widget.onAbrir({
    for (final MapEntry(key: medio, value: campo) in _campos.entries)
      medio: parseDecimal(campo.text, decimales: decimalesDinero) ?? 0,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final formato = [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))];
    return Card(
      child: Padding(
        padding: EdgeInsets.all(espaciado.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.lg,
          children: [
            Text(
              'Abrir la bóveda',
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Escribe lo que hay ahora de cada forma de pago. Lo que no '
              'haya, déjalo vacío.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            Wrap(
              spacing: espaciado.md,
              runSpacing: espaciado.md,
              children: [
                for (final MapEntry(key: medio, value: campo)
                    in _campos.entries)
                  SizedBox(
                    width: 240,
                    child: TextField(
                      controller: campo,
                      autofocus: medio == MedioPago.values.first,
                      textAlign: TextAlign.right,
                      inputFormatters: formato,
                      textInputAction: medio == MedioPago.values.last
                          ? TextInputAction.done
                          : TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: medio.etiqueta,
                        prefixText: medio.moneda == Moneda.dolares
                            ? r'$ '
                            : 'Bs ',
                      ),
                      onSubmitted: medio == MedioPago.values.last
                          ? (_) => _abrir()
                          : null,
                    ),
                  ),
              ],
            ),
            BotonesCrear(
              etiqueta: 'Abrir bóveda',
              guardando: false,
              onCrear: _abrir,
            ),
          ],
        ),
      ),
    );
  }
}
