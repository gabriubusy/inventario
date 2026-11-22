import 'package:flutter/material.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/clientes/domain/deuda_cliente.dart';
import 'package:inventario/features/clientes/presentation/fila_cliente.dart';

/// Search box, "Con deuda / Todos" and the customers, one row each.
class ListaClientes extends StatelessWidget {
  const ListaClientes({
    super.key,
    required this.clientes,
    required this.elegidoId,
    required this.onElegir,
    required this.busqueda,
    required this.focoBusqueda,
    required this.soloConDeuda,
    required this.onFiltro,
  });

  final List<DeudaCliente> clientes;
  final String? elegidoId;
  final ValueChanged<String> onElegir;
  final TextEditingController busqueda;
  final FocusNode focoBusqueda;
  final bool soloConDeuda;
  final ValueChanged<bool> onFiltro;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(espaciado.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.md,
              children: [
                TextField(
                  controller: busqueda,
                  focusNode: focoBusqueda,
                  decoration: const InputDecoration(
                    hintText: 'Buscar cliente (Ctrl+K)',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                Tooltip(
                  message: 'Con deuda · Alt+D\nTodos · Alt+T',
                  child: ExcludeFocus(
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: true, label: Text('Con deuda')),
                        ButtonSegment(value: false, label: Text('Todos')),
                      ],
                      selected: {soloConDeuda},
                      onSelectionChanged: (v) => onFiltro(v.first),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: clientes.isEmpty
                ? Center(
                    child: Text(
                      soloConDeuda
                          ? 'Nadie te debe nada'
                          : 'No hay clientes que coincidan',
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: clientes.length,
                    itemBuilder: (context, i) => FilaCliente(
                      deuda: clientes[i],
                      elegido: clientes[i].cliente.id == elegidoId,
                      onElegir: () => onElegir(clientes[i].cliente.id),
                    ),
                  ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: tema.colorScheme.outlineVariant),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(espaciado.md),
              child: Text(
                '↑ ↓ moverse · Ctrl+E editar el elegido',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
