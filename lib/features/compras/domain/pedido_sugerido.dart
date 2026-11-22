import 'package:inventario/core/numeros.dart';
import 'package:inventario/core/texto.dart';
import 'package:inventario/features/compras/domain/grupo_sugerido.dart';
import 'package:inventario/features/compras/domain/linea_sugerida.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';

/// A restock order tops the stock up to this many times its minimum.
const factorReposicion = 2;

/// Key of the group of products that no supplier is known for.
const claveSinProveedor = '';

/// The suggestion: one group per supplier, plus the products that could
/// not be placed because they have no brand yet.
class PedidoSugerido {
  const PedidoSugerido({required this.grupos, this.sinMarca = const []});

  final List<GrupoSugerido> grupos;

  /// Low products with no brand lot: nothing to restock from.
  final List<Producto> sinMarca;

  int get lineas => grupos.fold(0, (n, g) => n + g.lineas.length);
}

/// What is missing to reach [factorReposicion] × the minimum, in pieces for
/// products counted in pieces and scaled quantity for the rest.
int faltante(Producto producto) {
  final falta = producto.minimo * factorReposicion - producto.medida;
  return falta > 0 ? falta : 0;
}

/// The lot to restock: the one with most stock among those with a supplier;
/// else the one with most stock. Null when the product has no lots.
LoteMarca? loteParaReponer(Producto producto) {
  LoteMarca? mejor;
  for (final lote in producto.lotes) {
    if (mejor == null || _vale(lote, mejor)) mejor = lote;
  }
  return mejor;
}

bool _vale(LoteMarca candidato, LoteMarca actual) {
  final conProveedor = candidato.proveedor.isNotEmpty;
  if (conProveedor != actual.proveedor.isNotEmpty) return conProveedor;
  return candidato.cantidad > actual.cantidad;
}

LineaSugerida _linea(Producto producto, LoteMarca lote) {
  final falta = faltante(producto);
  final conPiezas = producto.forma.cuentaPiezas;
  final enStock = producto.piezas + producto.piezasAbiertas;
  // Pieces weigh about what the ones in stock weigh; unknown without any.
  final peso = !conPiezas
      ? falta
      : enStock == 0
      ? 0
      : dividirRedondeando(producto.cantidad * falta, enStock);
  return LineaSugerida(
    producto: producto,
    lote: lote,
    piezas: conPiezas ? falta : 0,
    cantidad: peso,
    costo: lote.costo ?? 0,
  );
}

/// Builds the order for [porReponer] (sold-out and low products, see
/// `porReponer`), grouped by the supplier of each product's lot. Groups
/// keep the order products arrive in; the one without supplier goes last.
PedidoSugerido sugerirPedido(List<Producto> porReponer) {
  final claves = <String>[];
  final nombres = <String, String>{};
  final lineas = <String, List<LineaSugerida>>{};
  final sinMarca = <Producto>[];
  for (final producto in porReponer) {
    final lote = loteParaReponer(producto);
    if (lote == null) {
      sinMarca.add(producto);
      continue;
    }
    final clave = normalizarParaBusqueda(lote.proveedor);
    if (!lineas.containsKey(clave)) {
      claves.add(clave);
      nombres[clave] = lote.proveedor;
    }
    lineas.putIfAbsent(clave, () => []).add(_linea(producto, lote));
  }
  return PedidoSugerido(
    grupos: [
      for (final clave in [
        ...claves.where((c) => c != claveSinProveedor),
        ...claves.where((c) => c == claveSinProveedor),
      ])
        GrupoSugerido(
          clave: clave,
          proveedor: nombres[clave]!,
          lineas: lineas[clave]!,
        ),
    ],
    sinMarca: sinMarca,
  );
}
