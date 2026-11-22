import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/compras/domain/linea_sugerida.dart';
import 'package:inventario/features/productos/presentation/textos_producto.dart';

/// One suggested line: stock against minimum, and the amount, cost and
/// total to edit. Unticking leaves it out of the order.
class FilaLineaSugerida extends StatefulWidget {
  const FilaLineaSugerida({
    super.key,
    required this.linea,
    required this.onCambio,
  });

  static const anchoPiezas = 72.0;
  static const anchoCantidad = 112.0;
  static const anchoCosto = 100.0;
  static const anchoTotal = 88.0;

  final LineaSugerida linea;
  final ValueChanged<LineaSugerida Function(LineaSugerida)> onCambio;

  @override
  State<FilaLineaSugerida> createState() => _FilaLineaSugeridaState();
}

class _FilaLineaSugeridaState extends State<FilaLineaSugerida> {
  late final _piezas = TextEditingController(
    text: widget.linea.piezas == 0 ? '' : '${widget.linea.piezas}',
  );
  late final _cantidad = TextEditingController(
    text: formatDecimal(
      widget.linea.cantidad,
      decimales: widget.linea.producto.forma.unidad.decimales,
    ),
  );
  late final _costo = TextEditingController(
    text: widget.linea.costo == 0
        ? ''
        : formatDecimal(
            widget.linea.costo,
            decimales: decimalesDinero,
            minDecimales: decimalesDinero,
          ),
  );

  @override
  void dispose() {
    _piezas.dispose();
    _cantidad.dispose();
    _costo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    final linea = widget.linea;
    final producto = linea.producto;
    final unidad = producto.forma.unidad;
    final suave = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    const cifras = [FontFeature.tabularFigures()];
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: espaciado.md,
        vertical: espaciado.sm,
      ),
      child: Opacity(
        opacity: linea.incluida ? 1 : 0.45,
        child: Row(
          spacing: espaciado.md,
          children: [
            Checkbox(
              value: linea.incluida,
              onChanged: (v) =>
                  widget.onCambio((l) => l.copyWith(incluida: v ?? true)),
            ),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    producto.nombre,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(linea.lote.marca, style: suave),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${textoPrincipal(producto)} → '
                '${textoCantidadMinima(producto)}',
                style: tema.textTheme.bodyMedium?.copyWith(
                  fontFeatures: cifras,
                ),
              ),
            ),
            if (producto.forma.cuentaPiezas)
              SizedBox(
                width: FilaLineaSugerida.anchoPiezas,
                child: TextField(
                  controller: _piezas,
                  textAlign: TextAlign.right,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Piezas',
                  ),
                  onChanged: (t) => widget.onCambio(
                    (l) => l.copyWith(piezas: int.tryParse(t.trim()) ?? 0),
                  ),
                ),
              ),
            SizedBox(
              width: FilaLineaSugerida.anchoCantidad,
              child: TextField(
                controller: _cantidad,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Pedir',
                  suffixText: unidad.simbolo,
                ),
                onChanged: (t) => widget.onCambio(
                  (l) => l.copyWith(cantidad: unidad.leer(t) ?? 0),
                ),
              ),
            ),
            SizedBox(
              width: FilaLineaSugerida.anchoCosto,
              child: TextField(
                controller: _costo,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Costo',
                  suffixText: '\$/${unidad.simbolo}',
                ),
                onChanged: (t) => widget.onCambio(
                  (l) => l.copyWith(
                    costo: parseDecimal(t, decimales: decimalesDinero) ?? 0,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: FilaLineaSugerida.anchoTotal,
              child: Text(
                linea.completa ? formatearDolares(linea.subtotal) : '—',
                textAlign: TextAlign.right,
                style: tema.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: cifras,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
