import 'package:flutter/material.dart';
import 'package:inventario/app/colores_fila.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/seguir_elegido.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/clientes/domain/deuda_cliente.dart';
import 'package:inventario/features/clientes/presentation/chip_estado_cobro.dart';
import 'package:inventario/features/clientes/presentation/texto_estado_cobro.dart';

/// One customer in the list: name, how their debt stands and how much.
class FilaCliente extends StatelessWidget {
  const FilaCliente({
    super.key,
    required this.deuda,
    required this.elegido,
    required this.onElegir,
  });

  static const _alto = 64.0;

  final DeudaCliente deuda;
  final bool elegido;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final fila = ColoresFila.de(context, elegida: elegido);
    return SeguirElegido(
      elegido: elegido,
      child: Semantics(
        selected: elegido,
        button: true,
        child: InkWell(
          onTap: onElegir,
          child: DecoratedBox(
            decoration: fila.decoracion(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _alto),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: espaciado.lg,
                  vertical: espaciado.sm,
                ),
                child: Row(
                  spacing: espaciado.md,
                  children: [
                    Expanded(
                      child: Text(
                        deuda.cliente.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: fila.texto,
                          fontWeight: elegido
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: espaciado.xs,
                      children: [
                        Text(
                          formatearDolares(deuda.debe),
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: fila.texto,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        ChipEstadoCobro(
                          estado: deuda.estado,
                          texto: textoEstadoCobro(deuda.estado, deuda.dias),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
