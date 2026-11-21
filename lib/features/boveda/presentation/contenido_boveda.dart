import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/domain/filtro_boveda.dart';
import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/caja/presentation/lista_movimientos_caja.dart';
import 'package:inventario/features/caja/presentation/saldos_caja.dart';

/// Balances by way of paying on the left, every movement on the right.
class ContenidoBoveda extends StatelessWidget {
  const ContenidoBoveda({
    super.key,
    required this.boveda,
    required this.periodo,
    required this.filtro,
    required this.onFiltrar,
    required this.onCerrar,
  });

  static const _anchoSaldos = 320.0;

  final ControladorBoveda boveda;
  final PeriodoBoveda periodo;
  final FiltroBoveda filtro;
  final ValueChanged<FiltroBoveda> onFiltrar;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final saldos = boveda.saldosDe(periodo);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: espaciado.xl,
      children: [
        SizedBox(
          width: _anchoSaldos,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: espaciado.md,
            children: [
              SaldosCaja(
                saldos: saldos,
                total: totalEnDolares(saldos, boveda.tasaDeHoy),
                titulo: 'Debería haber ahora',
              ),
              Text(
                'Las ventas no entran aquí: se cuadran en la Caja.',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: colores.onSurfaceVariant,
                ),
              ),
              FilledButton(
                onPressed: onCerrar,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: colores.secondary,
                  foregroundColor: colores.onSecondary,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: espaciado.sm,
                  children: [
                    const Text('Cerrar bóveda'),
                    TeclaAtajo('Ctrl+S', color: colores.onSecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListaMovimientosCaja(
            titulo: 'Movimientos de la bóveda',
            movimientos: [
              for (final m in boveda.movimientosDe(periodo))
                if (filtro.acepta(m)) m,
            ],
            filtros: ExcludeFocus(
              child: Wrap(
                spacing: espaciado.sm,
                children: [
                  for (final f in FiltroBoveda.values)
                    ChoiceChip(
                      label: Text(f.etiqueta),
                      selected: f == filtro,
                      showCheckmark: false,
                      onSelected: (_) => onFiltrar(f),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
