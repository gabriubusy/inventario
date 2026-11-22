import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/numeros.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/compras/domain/linea_compra.dart';
import 'package:inventario/features/compras/presentation/aviso_subida_costo.dart';
import 'package:inventario/features/compras/presentation/opciones_marca_compra.dart';
import 'package:inventario/features/entradas/presentation/buscador_producto_entrada.dart';
import 'package:inventario/features/entradas/presentation/campo_cantidad_recibida.dart';
import 'package:inventario/features/entradas/presentation/controlador_cantidad.dart';
import 'package:inventario/features/entradas/presentation/producto_elegido.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/margen_de_lote.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/productos/presentation/con_etiqueta.dart';

/// Adds one product line to the invoice: product, brand, amounts and cost.
/// Enter on the cost (or Ctrl+Enter anywhere) adds it and starts the next.
class EditorLineaCompra extends StatefulWidget {
  const EditorLineaCompra({
    super.key,
    required this.productos,
    required this.proveedor,
    required this.onAgregar,
    this.conOtraMarca = true,
    this.onSubirPrecio,
  });

  final List<Producto> productos;

  /// False to only offer brands already in stock, as when sending back.
  final bool conOtraMarca;

  /// The invoice's supplier, whose brands are offered.
  final String proveedor;
  final ValueChanged<LineaCompra> onAgregar;

  /// Asks to raise a brand's selling price (Alt+U on the cost alert); left out where
  /// the price can't change.
  final void Function(Producto producto, LoteMarca lote, int precio)?
  onSubirPrecio;

  @override
  State<EditorLineaCompra> createState() => EditorLineaCompraState();
}

class EditorLineaCompraState extends State<EditorLineaCompra> {
  final _formulario = GlobalKey<FormState>();
  final _busqueda = TextEditingController();
  final _marca = TextEditingController();
  final _piezas = TextEditingController();
  final _cantidad = ControladorCantidad();
  final _costo = TextEditingController();

  /// What the invoice says for the whole line, when it gives no unit cost.
  final _total = TextEditingController();
  final _focoBusqueda = FocusNode();
  final _focoMarca = FocusNode();
  final _focoPiezas = FocusNode();
  final _focoCantidad = FocusNode();
  Producto? _producto;
  int? _lote;

  // Price raised from the alert of the brand chosen now.
  int? _precioSubido;

  @override
  void initState() {
    super.initState();
    for (final c in [_costo, _total, _cantidad]) {
      c.addListener(_refrescar);
    }
  }

  void _refrescar() => setState(() {});

  @override
  void dispose() {
    for (final c in [_busqueda, _marca, _piezas, _cantidad, _costo, _total]) {
      c.dispose();
    }
    for (final f in [_focoBusqueda, _focoMarca, _focoPiezas, _focoCantidad]) {
      f.dispose();
    }
    super.dispose();
  }

  // The brand index points into this supplier's lots: another supplier has
  // other lots, so the choice starts again.
  @override
  void didUpdateWidget(covariant EditorLineaCompra oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (normalizarParaBusqueda(oldWidget.proveedor) !=
        normalizarParaBusqueda(widget.proveedor)) {
      _lote = null;
    }
  }

  List<LoteMarca> get _lotes {
    final producto = _producto;
    if (producto == null) return const [];
    final clave = normalizarParaBusqueda(widget.proveedor);
    return [
      for (final l in producto.lotes)
        if (normalizarParaBusqueda(l.proveedor) == clave) l,
    ];
  }

  void _enfocarDespues(FocusNode foco) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) foco.requestFocus();
      });

  void _enfocarCantidades() => _enfocarDespues(
    _lote == null
        ? _focoMarca
        : (_producto?.forma.cuentaPiezas ?? false)
        ? _focoPiezas
        : _focoCantidad,
  );

  void _elegirProducto(Producto producto) {
    setState(() => _producto = producto);
    _elegirLote(_lotes.isEmpty ? null : 0);
  }

  /// Also offers the brand's last cost, so a repeat purchase is just Enter.
  void _elegirLote(int? indice) {
    setState(() {
      _lote = indice;
      _precioSubido = null;
    });
    final costo = indice == null ? null : _lotes[indice].costo;
    _costo.text = costo == null
        ? ''
        : formatDecimal(costo, decimales: decimalesDinero, minDecimales: 2);
    _enfocarCantidades();
  }

  /// Alt+1… from the window; the last number is "Otra marca".
  void elegirMarca(int indice) {
    final limite = widget.conOtraMarca ? _lotes.length : _lotes.length - 1;
    if (_producto == null || indice > limite) return;
    _elegirLote(indice == _lotes.length ? null : indice);
  }

  void _cambiarProducto() {
    setState(() {
      _producto = null;
      _lote = null;
      _precioSubido = null;
    });
    for (final c in [_busqueda, _marca, _piezas, _cantidad, _costo, _total]) {
      c.clear();
    }
    _enfocarDespues(_focoBusqueda);
  }

  /// Puts a line already added back in the fields, to correct it.
  void cargar(LineaCompra linea) {
    final producto = widget.productos
        .where((p) => p.id == linea.productoId)
        .firstOrNull;
    if (producto == null) return;
    setState(() => _producto = producto);
    final indice = _lotes.indexWhere(
      (l) =>
          normalizarParaBusqueda(l.marca) ==
          normalizarParaBusqueda(linea.marca),
    );
    setState(() {
      _lote = indice == -1 ? null : indice;
      _precioSubido = null;
    });
    final forma = producto.forma;
    _marca.text = indice == -1 ? linea.marca : '';
    _piezas.text = forma.cuentaPiezas
        ? formatDecimal(linea.piezas, decimales: 0)
        : '';
    _cantidad.text = formatDecimal(
      linea.cantidad,
      decimales: forma.unidad.decimales,
    );
    _costo.text = formatDecimal(
      linea.costo,
      decimales: decimalesDinero,
      minDecimales: decimalesDinero,
    );
    _total.clear();
    _enfocarCantidades();
  }

  /// Cost per kg/l/und typed, or worked out from the line's total.
  int? _costoLeido(Producto producto) {
    final costo = parseDecimal(_costo.text, decimales: decimalesDinero);
    if (costo != null) return costo;
    final total = parseDecimal(_total.text, decimales: decimalesDinero);
    final forma = producto.forma;
    final cantidad = CampoCantidadRecibida.leer(
      _cantidad,
      forma.unidad.decimales,
      unidad: forma.unidad,
    );
    if (total == null || cantidad <= 0) return null;
    return dividirRedondeando(
      total * forma.unidad.fraccionesPorUnidad,
      cantidad,
    );
  }

  /// Adds the line if it is complete; true when added.
  bool agregar() {
    final producto = _producto;
    if (producto == null || !(_formulario.currentState?.validate() ?? false)) {
      return false;
    }
    final lote = _lote;
    final forma = producto.forma;
    widget.onAgregar(
      LineaCompra(
        productoId: producto.id,
        producto: producto.nombre,
        forma: forma,
        marca: lote == null ? _marca.text.trim() : _lotes[lote].marca,
        piezas: forma.cuentaPiezas ? CampoCantidadRecibida.leer(_piezas, 0) : 0,
        cantidad: CampoCantidadRecibida.leer(
          _cantidad,
          forma.unidad.decimales,
          unidad: forma.unidad,
        ),
        costo: _costoLeido(producto)!,
      ),
    );
    _cambiarProducto();
    return true;
  }

  /// The cost alert of the brand chosen, or null when there is none.
  _SubidaDeCosto? get _subida {
    final producto = _producto;
    final indice = _lote;
    if (producto == null || indice == null) return null;
    final lote = _lotes[indice];
    final anterior = lote.costo;
    final nuevo = _costoLeido(producto);
    if (anterior == null || nuevo == null || !alertaDeCosto(anterior, nuevo)) {
      return null;
    }
    final precio = _precioSubido ?? lote.precio;
    return _SubidaDeCosto(
      lote: lote,
      anterior: anterior,
      nuevo: nuevo,
      precio: precio,
      sugerido: lote.precio == null
          ? null
          : precioSugerido(
              precio: lote.precio!,
              costoAnterior: anterior,
              costoNuevo: nuevo,
            ),
    );
  }

  /// Alt+U: asks to sell the brand at the price that keeps its old margin.
  void subirPrecio() {
    final producto = _producto;
    final subida = _subida;
    final sugerido = subida?.sugerido;
    final subir = widget.onSubirPrecio;
    if (producto == null ||
        subida == null ||
        sugerido == null ||
        subir == null ||
        _precioSubido != null) {
      return;
    }
    subir(producto, subida.lote, sugerido);
    setState(() => _precioSubido = sugerido);
  }

  void _enterEnCosto() {
    if (HardwareKeyboard.instance.isControlPressed) return;
    agregar();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    final subida = _subida;
    final producto = _producto;
    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: espaciado.md,
        children: [
          if (producto == null)
            BuscadorProductoEntrada(
              productos: widget.productos,
              controller: _busqueda,
              focusNode: _focoBusqueda,
              onElegir: _elegirProducto,
              validator: (_) => 'Elige un producto de la lista',
            )
          else ...[
            ProductoElegido(producto: producto, onCambiar: _cambiarProducto),
            ConEtiqueta(
              etiqueta: 'Marca',
              ayuda: widget.conOtraMarca
                  ? 'Alt+1… elige la marca\n'
                        'Otra marca: una nueva para este proveedor'
                  : 'Alt+1… elige la marca',
              child: ExcludeFocus(
                child: OpcionesMarcaCompra(
                  producto: producto,
                  lotes: _lotes,
                  elegido: _lote,
                  onElegir: _elegirLote,
                  conOtraMarca: widget.conOtraMarca,
                ),
              ),
            ),
            // Two rows: with everything in one, the quantity field was left
            // too narrow to read what was typed next to the "kg | g" switch.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: espaciado.md,
              children: [
                if (_lote == null)
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _marca,
                      focusNode: _focoMarca,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Marca'),
                      validator: (t) =>
                          (t == null || t.trim().isEmpty) ? 'Falta' : null,
                    ),
                  ),
                if (producto.forma.cuentaPiezas)
                  Expanded(
                    flex: 2,
                    child: CampoCantidadRecibida(
                      etiqueta: 'Piezas',
                      controller: _piezas,
                      focusNode: _focoPiezas,
                      decimales: 0,
                    ),
                  ),
                Expanded(
                  flex: 3,
                  child: CampoCantidadRecibida(
                    etiqueta: producto.forma.cuentaPiezas ? 'Peso' : 'Cantidad',
                    controller: _cantidad,
                    focusNode: _focoCantidad,
                    decimales: producto.forma.unidad.decimales,
                    sufijo: producto.forma.unidad.simbolo,
                    unidad: producto.forma.unidad,
                  ),
                ),
                // Keeps the field half width, in line with the cost below.
                if (_lote != null && !producto.forma.cuentaPiezas)
                  const Spacer(flex: 3),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: espaciado.md,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _costo,
                    textAlign: TextAlign.right,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    ],
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'Costo /${producto.forma.unidad.simbolo}',
                      prefixText: r'$ ',
                    ),
                    validator: (_) {
                      final valor = _costoLeido(producto);
                      if (valor == null) return 'Costo o total';
                      return valor <= 0 ? 'Mayor que 0' : null;
                    },
                    onFieldSubmitted: (_) => _enterEnCosto(),
                  ),
                ),
                // Some invoices only give the line's total.
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _total,
                    textAlign: TextAlign.right,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    ],
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'o Total',
                      prefixText: r'$ ',
                    ),
                    onFieldSubmitted: (_) => _enterEnCosto(),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: espaciado.xs),
                  child: OutlinedButton(
                    onPressed: agregar,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    child: Row(
                      spacing: espaciado.sm,
                      children: [
                        const Text('Añadir'),
                        TeclaAtajo('Enter', color: colores.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (subida != null)
              AvisoSubidaCosto(
                subida: subidaDeCosto(subida.anterior, subida.nuevo)!,
                anterior: subida.anterior,
                nuevo: subida.nuevo,
                precio: subida.precio,
                sugerido: subida.sugerido,
                precioSubido: _precioSubido != null,
                onSubirPrecio: widget.onSubirPrecio == null
                    ? null
                    : subirPrecio,
              ),
          ],
        ],
      ),
    );
  }
}

/// What the cost alert needs once the typed cost is above the last one.
class _SubidaDeCosto {
  const _SubidaDeCosto({
    required this.lote,
    required this.anterior,
    required this.nuevo,
    required this.precio,
    required this.sugerido,
  });

  final LoteMarca lote;
  final int anterior;
  final int nuevo;
  final int? precio;
  final int? sugerido;
}
