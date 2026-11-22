import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/impresor_recibos.dart';
import 'package:inventario/features/recibos/domain/recibo.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';
import 'package:inventario/features/salidas/domain/linea_ticket.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/resultado_cobro.dart';
import 'package:inventario/features/salidas/domain/salida.dart';
import 'package:inventario/features/salidas/domain/ticket.dart';

class ImpresorFalso implements ImpresorRecibos {
  final List<(Recibo, FormatoRecibo)> impresos = [];
  bool imprime = true;

  @override
  Future<bool> imprimir(Recibo recibo, FormatoRecibo formato) async {
    impresos.add((recibo, formato));
    return imprime;
  }
}

/// A controller wired to in-memory repositories with one charged sale.
class EscenarioRecibos {
  EscenarioRecibos._(this.existencias, this.movimientos, this.salidas);

  static const _molida = Producto(
    id: 'p1',
    nombre: 'Carne molida',
    categoria: Categoria.carnes,
    forma: FormaConteo.porKilo,
    minimo: 0,
    lotes: [LoteMarca(marca: 'Propia', cantidad: 10000, precio: 620)],
  );

  final ControladorExistencias existencias;
  final ControladorMovimientos movimientos;
  final ControladorSalidas salidas;

  static Future<EscenarioRecibos> crear() async {
    final existencias = ControladorExistencias(
      RepositorioProductosEnMemoria([_molida]),
    );
    await existencias.cargar();
    final movimientos = ControladorMovimientos(
      RepositorioMovimientosEnMemoria(),
    );
    final salidas = ControladorSalidas(
      existencias,
      movimientos: movimientos,
      ventas: RepositorioVentasEnMemoria(),
      tasaDeHoy: () => 9647,
    );
    return EscenarioRecibos._(existencias, movimientos, salidas);
  }

  Future<ResultadoCobro> cobrar() => salidas.cobrar(
    const Ticket([
      LineaTicket(
        productoId: 'p1',
        producto: 'Carne molida',
        forma: FormaConteo.porKilo,
        salida: Salida(marca: 'Propia', cantidad: 2000),
        importe: 1240,
      ),
    ]),
    const [PagoVenta(medio: MedioPago.efectivoDolares, monto: 2000)],
  );

  void cerrar() {
    salidas.dispose();
    movimientos.dispose();
    existencias.dispose();
  }
}
