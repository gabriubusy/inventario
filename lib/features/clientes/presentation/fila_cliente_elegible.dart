import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';

/// A customer offered in the credit window, with what they already owe.
class FilaClienteElegible extends StatelessWidget {
  const FilaClienteElegible({
    super.key,
    required this.cliente,
    required this.debe,
    required this.vencido,
    required this.elegido,
    required this.onElegir,
  });

  final Cliente cliente;

  /// Dollar hundredths.
  final int debe;
  final int vencido;
  final bool elegido;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final alertas = context.coloresEstado;
    return ExcludeFocus(
      child: OutlinedButton(
        onPressed: onElegir,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.symmetric(
            horizontal: espaciado.lg,
            vertical: espaciado.md,
          ),
          backgroundColor: elegido
              ? colores.primary.withValues(alpha: 0.10)
              : null,
          side: BorderSide(
            color: elegido ? colores.primary : colores.outlineVariant,
            width: elegido ? 2 : 1,
          ),
        ),
        child: Row(
          spacing: espaciado.md,
          children: [
            Expanded(
              child: Text(
                cliente.nombre,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: elegido ? colores.primary : colores.onSurface,
                  fontWeight: elegido ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (debe > 0)
              Text(
                vencido > 0
                    ? 'Debe ${formatearDolares(debe)} · vencido'
                    : 'Debe ${formatearDolares(debe)}',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: vencido > 0
                      ? alertas.textoAgotado
                      : colores.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
