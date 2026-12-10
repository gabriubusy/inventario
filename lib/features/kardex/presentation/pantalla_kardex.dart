import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/kardex/domain/filtro_kardex.dart';
import 'package:inventario/features/kardex/domain/linea_kardex.dart';
import 'package:inventario/features/kardex/domain/resumen_kardex.dart';
import 'package:inventario/features/kardex/presentation/filtros_kardex.dart';
import 'package:inventario/features/kardex/presentation/historial_general.dart';
import 'package:inventario/features/kardex/presentation/resumen_kardex_tarjetas.dart';
import 'package:inventario/features/kardex/presentation/tabla_kardex.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/domain/tipo_movimiento.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/domain/producto.dart';

const _teclasGrupo = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
];

/// F8: every movement of one product with the balance after each. Without
/// [productoId] it shows the whole history, by pages, with its filters.
class PantallaKardex extends StatefulWidget {
  const PantallaKardex({
    super.key,
    required this.movimientos,
    required this.existencias,
    this.productoId,
  });

  static const _anchoMaximo = 1240.0;

  final ControladorMovimientos movimientos;
  final ControladorExistencias existencias;
  final String? productoId;

  @override
  State<PantallaKardex> createState() => _PantallaKardexState();
}

class _PantallaKardexState extends State<PantallaKardex> {
  late String? _productoId = widget.productoId;
  GrupoMovimiento? _grupo;
  var _periodo = PeriodoKardex.semana;
  String? _marca;

  Producto? get _producto {
    for (final p in widget.existencias.productos) {
      if (p.id == _productoId) return p;
    }
    return null;
  }

  void _elegir(String productoId) => setState(() {
    _productoId = productoId;
    _marca = null;
  });

  void _verTodo() => setState(() => _productoId = null);

  void _siguientePeriodo() => setState(() {
    const valores = PeriodoKardex.values;
    _periodo = valores[(_periodo.index + 1) % valores.length];
  });

  /// With no product chosen the whole history brings its own shortcuts.
  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.escape): () =>
        unawaited(Navigator.of(context).maybePop()),
    if (_producto != null) ...{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): _verTodo,
      const SingleActivator(LogicalKeyboardKey.keyP, alt: true):
          _siguientePeriodo,
      for (final (i, tecla) in _teclasGrupo.indexed)
        SingleActivator(tecla, alt: true): () => setState(
          () => _grupo = FiltrosKardex.etiquetasGrupo.keys.elementAt(i),
        ),
    },
  };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final producto = _producto;
    return AtajosDeTeclado(
      atajos: _atajos,
      child: Scaffold(
        drawer: cajonDeLaApp(context),
        appBar: AppBar(
          leading: const MenuYVolver(),
          leadingWidth: MenuYVolver.ancho,
          title: Text(switch (producto) {
            final p? => 'Historial · ${p.nombre}',
            null => 'Historial de movimientos',
          }),
          actions: [
            if (producto != null)
              TextButton(
                onPressed: _verTodo,
                child: Row(
                  spacing: espaciado.sm,
                  children: [
                    const Text('Todo el historial'),
                    TeclaAtajo('Ctrl+K', color: colores.onSurfaceVariant),
                  ],
                ),
              ),
            SizedBox(width: espaciado.lg),
          ],
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([
            widget.movimientos,
            widget.existencias,
          ]),
          builder: (context, _) => Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: PantallaKardex._anchoMaximo,
              ),
              child: switch (producto) {
                final producto? => _Kardex(
                  producto: producto,
                  movimientos: widget.movimientos,
                  grupo: _grupo,
                  periodo: _periodo,
                  marca: _marca,
                  onGrupo: (g) => setState(() => _grupo = g),
                  onPeriodo: (p) => setState(() => _periodo = p),
                  onMarca: (m) => setState(() => _marca = m),
                ),
                null => HistorialGeneral(
                  movimientos: widget.movimientos.todos,
                  hoy: widget.movimientos.hoy,
                  onProducto: _elegir,
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Kardex extends StatelessWidget {
  const _Kardex({
    required this.producto,
    required this.movimientos,
    required this.grupo,
    required this.periodo,
    required this.marca,
    required this.onGrupo,
    required this.onPeriodo,
    required this.onMarca,
  });

  final Producto producto;
  final ControladorMovimientos movimientos;
  final GrupoMovimiento? grupo;
  final PeriodoKardex periodo;
  final String? marca;
  final ValueChanged<GrupoMovimiento?> onGrupo;
  final ValueChanged<PeriodoKardex> onPeriodo;
  final ValueChanged<String?> onMarca;

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    final hoy = movimientos.hoy;
    final marca = this.marca;
    // With one brand chosen, the balance follows that lot alone.
    final stock = marca == null
        ? producto.cantidad
        : producto.lotes
              .where((l) => esDeMarca(l.marca, marca))
              .fold(0, (total, l) => total + l.cantidad);
    final propios = [
      for (final m in movimientos.todos)
        if (m.productoId == producto.id &&
            (marca == null || esDeMarca(m.marca, marca)))
          m,
    ];
    final todas = lineasKardex(propios, stock);
    final delPeriodo = filtrarKardex(todas, periodo: periodo, hoy: hoy);
    final visibles = filtrarKardex(
      todas,
      grupo: grupo,
      periodo: periodo,
      hoy: hoy,
    );
    // Slivers, so the rows are built as they are scrolled into view.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.all(espaciado.xl),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: ResumenKardexTarjetas(
                  producto: producto,
                  resumen: ResumenKardex.de(delPeriodo),
                  periodo: periodo.etiqueta.toLowerCase(),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: espaciado.lg)),
              SliverToBoxAdapter(
                child: FiltrosKardex(
                  grupo: grupo,
                  periodo: periodo,
                  // One brand can come from two suppliers; listed once.
                  marcas: {for (final l in producto.lotes) l.marca}.toList(),
                  marca: marca,
                  onGrupo: onGrupo,
                  onPeriodo: onPeriodo,
                  onMarca: onMarca,
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: espaciado.md)),
              TablaKardex(
                lineas: visibles,
                unidad: producto.forma.unidad,
                hoy: hoy,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
