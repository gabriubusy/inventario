import 'package:flutter/material.dart';
import 'package:inventario/app/colores_estado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/fechas.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/movimientos/presentation/textos_movimiento.dart';

/// Column widths shared by the whole history's header and its rows. There
/// is no balance here: a running balance only means something per product.
class ColumnasHistorial extends StatelessWidget {
  const ColumnasHistorial({
    super.key,
    required this.fecha,
    required this.tipo,
    required this.producto,
    required this.detalle,
    required this.entra,
    required this.sale,
  });

  static const _anchoFecha = 110.0;
  static const _anchoTipo = 110.0;
  static const _anchoCifra = 100.0;

  final Widget fecha;
  final Widget tipo;
  final Widget producto;
  final Widget detalle;
  final Widget entra;
  final Widget sale;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: context.espaciado.md,
      children: [
        SizedBox(width: _anchoFecha, child: fecha),
        SizedBox(width: _anchoTipo, child: tipo),
        Expanded(flex: 3, child: producto),
        Expanded(flex: 2, child: detalle),
        SizedBox(width: _anchoCifra, child: entra),
        SizedBox(width: _anchoCifra, child: sale),
      ],
    );
  }
}

/// One movement of any product; tapping it opens that product's history.
class FilaHistorial extends StatelessWidget {
  const FilaHistorial({
    super.key,
    required this.movimiento,
    required this.hoy,
    required this.onProducto,
  });

  final Movimiento movimiento;
  final DateTime hoy;
  final ValueChanged<String> onProducto;

  String get _detalle {
    final m = movimiento;
    return [
      m.marca,
      if (m.proveedor.isNotEmpty && m.tipo == TipoMovimiento.entrada)
        m.proveedor,
      if (m.nota.isNotEmpty) m.nota,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final m = movimiento;
    const cifras = [FontFeature.tabularFigures()];
    final base = tema.textTheme.bodyMedium?.copyWith(fontFeatures: cifras);
    final fuerte = base?.copyWith(fontWeight: FontWeight.w600);
    final tinta = switch (m.tipo.grupo) {
      GrupoMovimiento.ventas => colores.primary,
      GrupoMovimiento.entradas => colores.tertiary,
      GrupoMovimiento.perdidas => context.coloresEstado.textoBajo,
    };
    final unidad = m.forma.unidad;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colores.outlineVariant)),
      ),
      child: InkWell(
        onTap: () => onProducto(m.productoId),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: espaciado.lg,
            vertical: espaciado.sm + 2,
          ),
          child: ColumnasHistorial(
            fecha: Text(
              '${formatearFechaCorta(m.fecha, hoy)} ${textoHora(m.fecha)}',
              style: base?.copyWith(color: colores.onSurfaceVariant),
            ),
            tipo: Text(
              m.tipo.etiqueta.toUpperCase(),
              style: tema.textTheme.labelSmall?.copyWith(
                color: tinta,
                fontWeight: FontWeight.w600,
              ),
            ),
            producto: Text(
              m.producto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: fuerte,
            ),
            detalle: Text(
              _detalle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: base?.copyWith(color: colores.onSurfaceVariant),
            ),
            entra: Text(
              m.tipo.signo > 0 ? unidad.formatear(m.cantidad) : '',
              textAlign: TextAlign.right,
              style: fuerte?.copyWith(color: colores.tertiary),
            ),
            sale: Text(
              m.tipo.signo < 0 ? unidad.formatear(m.cantidad) : '',
              textAlign: TextAlign.right,
              style: fuerte,
            ),
          ),
        ),
      ),
    );
  }
}
