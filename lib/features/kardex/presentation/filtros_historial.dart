import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/kardex/domain/filtro_kardex.dart';

/// The whole history's filters: search (Ctrl+K), days (Alt+P) and brand.
class FiltrosHistorial extends StatelessWidget {
  const FiltrosHistorial({
    super.key,
    required this.busqueda,
    required this.focoBusqueda,
    required this.periodo,
    required this.marcas,
    required this.marca,
    required this.onPeriodo,
    required this.onMarca,
  });

  static const _anchoBusqueda = 360.0;

  final TextEditingController busqueda;
  final FocusNode focoBusqueda;
  final PeriodoKardex periodo;
  final List<String> marcas;

  /// Null means every brand.
  final String? marca;
  final ValueChanged<PeriodoKardex> onPeriodo;
  final ValueChanged<String?> onMarca;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final espaciado = context.espaciado;
    return Wrap(
      spacing: espaciado.md,
      runSpacing: espaciado.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: _anchoBusqueda,
          child: TextField(
            controller: busqueda,
            focusNode: focoBusqueda,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Buscar producto o marca',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: busqueda.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: busqueda.clear,
                      tooltip: 'Limpiar',
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        TeclaAtajo('Ctrl+K', color: colores.onSurfaceVariant),
        DropdownButton<PeriodoKardex>(
          value: periodo,
          focusColor: Colors.transparent,
          items: [
            for (final p in PeriodoKardex.values)
              DropdownMenuItem(value: p, child: Text(p.etiqueta)),
          ],
          onChanged: (p) => p == null ? null : onPeriodo(p),
        ),
        TeclaAtajo('Alt+P', color: colores.onSurfaceVariant),
        if (marcas.isNotEmpty)
          DropdownButton<String?>(
            value: marca,
            focusColor: Colors.transparent,
            items: [
              const DropdownMenuItem(child: Text('Todas las marcas')),
              for (final m in marcas)
                DropdownMenuItem(value: m, child: Text(m)),
            ],
            onChanged: onMarca,
          ),
      ],
    );
  }
}
