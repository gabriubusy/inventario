import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/clientes/domain/abono_cliente.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/clientes/presentation/lista_abonos_cliente.dart';
import 'package:inventario/features/clientes/presentation/tabla_facturas_cliente.dart';

/// The chosen customer: contact, what they owe, their credit sales and
/// the payments they made.
class FichaCliente extends StatelessWidget {
  const FichaCliente({
    super.key,
    required this.cliente,
    required this.cuentas,
    required this.abonos,
    required this.hoy,
    required this.numeroDe,
    required this.onEditar,
    this.onAbonar,
    this.aBolivares,
  });

  final Cliente cliente;

  /// The customer's credit sales, oldest first.
  final List<CuentaPorCobrar> cuentas;

  /// The customer's payments, newest first.
  final List<AbonoCliente> abonos;
  final DateTime hoy;
  final String Function(CuentaPorCobrar) numeroDe;
  final VoidCallback onEditar;

  /// Null while this customer owes nothing to collect.
  final VoidCallback? onAbonar;
  final int? Function(int)? aBolivares;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final subtitulo = tema.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final suave = tema.textTheme.bodyMedium?.copyWith(
      color: colores.onSurfaceVariant,
    );
    final debe = cuentas.fold(0, (suma, c) => suma + c.debe);
    final enBs = aBolivares?.call(debe);
    final contacto = [
      if (cliente.telefono.isNotEmpty) cliente.telefono,
      if (cliente.nota.isNotEmpty) cliente.nota,
    ].join(' · ');
    final porNumero = {for (final c in cuentas) c.venta.id: numeroDe(c)};
    return Card(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(espaciado.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: espaciado.xl,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: espaciado.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: espaciado.xs,
                    children: [
                      Text(
                        cliente.nombre,
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (contacto.isNotEmpty) Text(contacto, style: suave),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: onEditar,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: espaciado.sm,
                    children: [
                      const Text('Editar'),
                      TeclaAtajo('Ctrl+E', color: colores.onSurfaceVariant),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: espaciado.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Debe', style: suave),
                      Text(
                        formatearDolares(debe),
                        style: tema.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (enBs != null)
                        Text(formatearBolivares(enBs), style: suave),
                    ],
                  ),
                ),
                if (onAbonar != null)
                  FilledButton.icon(
                    onPressed: onAbonar,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    icon: const Icon(Icons.payments_outlined),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: espaciado.sm,
                      children: [
                        const Text('Cobrar abono'),
                        TeclaAtajo('Alt+P', color: colores.onPrimary),
                      ],
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.sm,
              children: [
                Text('Facturas a crédito', style: subtitulo),
                if (cuentas.isEmpty)
                  Text('Todavía no le has fiado nada', style: suave)
                else
                  TablaFacturasCliente(
                    cuentas: cuentas,
                    hoy: hoy,
                    numeroDe: numeroDe,
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.sm,
              children: [
                Text('Abonos', style: subtitulo),
                ListaAbonosCliente(
                  abonos: abonos,
                  hoy: hoy,
                  numeroDe: (a) => porNumero[a.ventaId] ?? '—',
                ),
              ],
            ),
            Text(
              'El abono se aplica a la factura más vieja. Cada abono entra '
              'a la caja abierta.',
              style: tema.textTheme.bodySmall?.copyWith(
                color: colores.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
