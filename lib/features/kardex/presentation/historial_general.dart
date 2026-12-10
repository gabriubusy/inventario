import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/kardex/domain/filtro_historial.dart';
import 'package:inventario/features/kardex/domain/filtro_kardex.dart';
import 'package:inventario/features/kardex/domain/pagina.dart';
import 'package:inventario/features/kardex/presentation/filtros_historial.dart';
import 'package:inventario/features/kardex/presentation/paginacion.dart';
import 'package:inventario/features/kardex/presentation/tabla_historial.dart';
import 'package:inventario/features/movimientos/domain/movimiento.dart';

/// Every product's movements, newest first, by pages: without a product
/// chosen the screen used to be an empty search box.
class HistorialGeneral extends StatefulWidget {
  const HistorialGeneral({
    super.key,
    required this.movimientos,
    required this.hoy,
    required this.onProducto,
  });

  final List<Movimiento> movimientos;
  final DateTime hoy;

  /// Opens one product's own history, with its balance.
  final ValueChanged<String> onProducto;

  @override
  State<HistorialGeneral> createState() => _HistorialGeneralState();
}

class _HistorialGeneralState extends State<HistorialGeneral> {
  final _busqueda = TextEditingController();
  final _focoBusqueda = FocusNode();
  var _periodo = PeriodoKardex.todo;
  String? _marca;
  var _numero = 1;

  @override
  void initState() {
    super.initState();
    _busqueda.addListener(_alBuscar);
  }

  @override
  void dispose() {
    _busqueda.removeListener(_alBuscar);
    _busqueda.dispose();
    _focoBusqueda.dispose();
    super.dispose();
  }

  // A narrower list starts at its first page again.
  void _alBuscar() => setState(() => _numero = 1);

  void _buscar() => _focoBusqueda.requestFocus();

  void _siguientePeriodo() => setState(() {
    const valores = PeriodoKardex.values;
    _periodo = valores[(_periodo.index + 1) % valores.length];
    _numero = 1;
  });

  List<Movimiento> get _filtrados => filtrarHistorial(
    widget.movimientos,
    texto: _busqueda.text,
    periodo: _periodo,
    marca: _marca,
    hoy: widget.hoy,
  );

  // Pagina keeps the number inside the pages there really are.
  void _irA(int numero) =>
      setState(() => _numero = Pagina.de(_filtrados, numero: numero).numero);

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.keyK, control: true): _buscar,
    const SingleActivator(LogicalKeyboardKey.keyP, alt: true):
        _siguientePeriodo,
    const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () =>
        _irA(_numero - 1),
    const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () =>
        _irA(_numero + 1),
  };

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    final pagina = Pagina.de(_filtrados, numero: _numero);
    return AtajosDeTeclado(
      atajos: _atajos,
      child: Padding(
        padding: EdgeInsets.all(espaciado.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FiltrosHistorial(
              busqueda: _busqueda,
              focoBusqueda: _focoBusqueda,
              periodo: _periodo,
              marcas: marcasDelHistorial(widget.movimientos),
              marca: _marca,
              onPeriodo: (p) => setState(() {
                _periodo = p;
                _numero = 1;
              }),
              onMarca: (m) => setState(() {
                _marca = m;
                _numero = 1;
              }),
            ),
            SizedBox(height: espaciado.md),
            Expanded(
              child: SingleChildScrollView(
                child: TablaHistorial(
                  movimientos: pagina.filas,
                  hoy: widget.hoy,
                  onProducto: widget.onProducto,
                ),
              ),
            ),
            SizedBox(height: espaciado.sm),
            // Out of the scroll, so the arrows are always in reach.
            Paginacion(
              numero: pagina.numero,
              paginas: pagina.paginas,
              total: pagina.total,
              onNumero: _irA,
            ),
          ],
        ),
      ),
    );
  }
}
