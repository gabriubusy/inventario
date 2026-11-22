import 'package:flutter/widgets.dart';
import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/fecha_numerica.dart';
import 'package:inventario/core/numeros.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/presentation/campo_cantidad.dart';

/// Text controllers of one brand row in the product form.
class LoteEditable {
  LoteEditable() : original = null;

  /// Prefilled with a saved brand, whose stock is kept as it was.
  LoteEditable.desde(LoteMarca lote, FormaConteo forma) : original = lote {
    marca.text = lote.marca;
    proveedor.text = lote.proveedor;
    if (forma.cuentaPiezas) {
      piezas.text = formatDecimal(lote.piezas, decimales: 0);
    }
    cantidad.text = formatDecimal(
      lote.cantidad,
      decimales: forma.unidad.decimales,
    );
    precio.text = _dinero(lote.precio);
    costo.text = _dinero(lote.costo);
    final vence = lote.vence;
    if (vence != null) this.vence.text = formatearFechaNumerica(vence);
  }

  static String _dinero(int? valor) => valor == null
      ? ''
      : formatDecimal(
          valor,
          decimales: decimalesDinero,
          minDecimales: decimalesDinero,
        );

  /// The saved brand this row edits; null for a new row.
  final LoteMarca? original;

  final marca = TextEditingController();
  final proveedor = TextEditingController();
  final piezas = TextEditingController();
  final cantidad = TextEditingController();
  final precio = TextEditingController();
  final costo = TextEditingController();
  final vence = TextEditingController();
  final focoMarca = FocusNode();
  final focoProveedor = FocusNode();

  List<TextEditingController> get _campos => [
    marca,
    proveedor,
    piezas,
    cantidad,
    precio,
    costo,
    vence,
  ];

  Listenable get cambios => Listenable.merge(_campos);

  /// An untouched row is skipped instead of failing validation.
  bool get vacio => _campos.every((c) => c.text.trim().isEmpty);

  /// Rows with stock stay: the stock only changes with entries and sales.
  bool get tieneExistencia => original?.tieneExistencia ?? false;

  /// Brand and supplier together identify a row.
  String get clave =>
      '${normalizarParaBusqueda(marca.text)}|${normalizarParaBusqueda(proveedor.text)}';

  int leerPiezas() => CampoCantidad.leer(piezas, 0);

  int leerCantidad(FormaConteo forma) =>
      CampoCantidad.leer(cantidad, forma.unidad.decimales);

  /// Null when left empty: the brand simply has no price yet.
  int? leerPrecio() => _leerDinero(precio);

  int? leerCosto() => _leerDinero(costo);

  /// Null when empty or not a real date; the form validates it first.
  DateTime? leerVence() => leerFechaNumerica(vence.text);

  static int? _leerDinero(TextEditingController campo) =>
      campo.text.trim().isEmpty
      ? null
      : CampoCantidad.leer(campo, decimalesDinero);

  LoteMarca leer(FormaConteo forma) => LoteMarca(
    marca: marca.text.trim(),
    proveedor: proveedor.text.trim(),
    piezas: forma.cuentaPiezas ? leerPiezas() : 0,
    piezaAbierta: forma.cuentaPiezas && (original?.piezaAbierta ?? false),
    cantidad: leerCantidad(forma),
    precio: leerPrecio(),
    costo: leerCosto(),
    vence: leerVence(),
  );

  void limpiar() {
    for (final campo in _campos) {
      campo.clear();
    }
  }

  void dispose() {
    for (final campo in _campos) {
      campo.dispose();
    }
    focoMarca.dispose();
    focoProveedor.dispose();
  }
}
