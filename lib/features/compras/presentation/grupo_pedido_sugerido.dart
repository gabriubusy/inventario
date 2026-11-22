import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/compras/application/controlador_pedido_sugerido.dart';
import 'package:inventario/features/compras/domain/grupo_sugerido.dart';
import 'package:inventario/features/compras/domain/pedido_sugerido.dart';
import 'package:inventario/features/compras/presentation/fila_linea_sugerida.dart';
import 'package:inventario/features/productos/presentation/campo_proveedor.dart';

/// One supplier's suggested order: its lines, last order date and subtotal.
class GrupoPedidoSugerido extends StatefulWidget {
  const GrupoPedidoSugerido({
    super.key,
    required this.grupo,
    required this.controlador,
    required this.proveedores,
    required this.hoy,
  });

  final GrupoSugerido grupo;
  final ControladorPedidoSugerido controlador;
  final List<String> proveedores;
  final DateTime hoy;

  @override
  State<GrupoPedidoSugerido> createState() => _GrupoPedidoSugeridoState();
}

class _GrupoPedidoSugeridoState extends State<GrupoPedidoSugerido> {
  late final _proveedor = TextEditingController(text: widget.grupo.proveedor);
  late final _factura = TextEditingController(text: widget.grupo.factura);
  final _foco = FocusNode();

  @override
  void dispose() {
    _proveedor.dispose();
    _factura.dispose();
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final grupo = widget.grupo;
    final ultimo = widget.controlador.ultimoPedidoA(grupo.proveedor);
    final suave = tema.textTheme.bodySmall?.copyWith(
      color: colores.onSurfaceVariant,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colores.outlineVariant),
        borderRadius: BorderRadius.circular(espaciado.md),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(espaciado.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: colores.surfaceContainerLowest,
              child: Padding(
                padding: EdgeInsets.all(espaciado.md),
                child: Row(
                  spacing: espaciado.md,
                  children: [
                    Expanded(
                      flex: 3,
                      child: grupo.clave == claveSinProveedor
                          ? CampoProveedor(
                              controller: _proveedor,
                              focusNode: _foco,
                              sugerencias: widget.proveedores,
                            )
                          : Text(
                              grupo.proveedor,
                              style: tema.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _factura,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'N° de factura (opcional)',
                        ),
                        onChanged: (t) =>
                            widget.controlador.ponerFactura(grupo.clave, t),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (grupo.clave == claveSinProveedor)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  espaciado.md,
                  espaciado.sm,
                  espaciado.md,
                  0,
                ),
                child: Text(
                  'Nadie trae estos productos todavía: elige el proveedor '
                  'antes de guardar.',
                  style: suave,
                ),
              ),
            for (final (i, linea) in grupo.lineas.indexed)
              FilaLineaSugerida(
                key: ValueKey('${grupo.clave}/${linea.producto.id}'),
                linea: linea,
                onCambio: (cambio) =>
                    widget.controlador.editarLinea(grupo.clave, i, cambio),
              ),
            Padding(
              padding: EdgeInsets.all(espaciado.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ultimo == null
                          ? 'Primer pedido a este proveedor'
                          : 'Último pedido a este proveedor: '
                                '${formatearFechaCorta(ultimo, widget.hoy)}',
                      style: suave,
                    ),
                  ),
                  Text('Subtotal ', style: suave),
                  Text(
                    formatearDolares(grupo.subtotal),
                    style: tema.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
