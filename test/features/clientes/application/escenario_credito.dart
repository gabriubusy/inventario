import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/data/repositorio_abonos_en_memoria.dart';
import 'package:inventario/features/clientes/data/repositorio_clientes_en_memoria.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/salidas/application/controlador_devoluciones.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';
import 'package:inventario/features/salidas/domain/linea_ticket.dart';
import 'package:inventario/features/salidas/domain/pago_venta.dart';
import 'package:inventario/features/salidas/domain/salida.dart';
import 'package:inventario/features/salidas/domain/ticket.dart';

const molida = Producto(
  id: 'p1',
  nombre: 'Carne molida',
  categoria: Categoria.carnes,
  forma: FormaConteo.porKilo,
  minimo: 0,
  lotes: [LoteMarca(marca: 'Propia', cantidad: 10000, precio: 620)],
);
const jamon = Producto(
  id: 'p2',
  nombre: 'Jamón de pierna',
  categoria: Categoria.embutidos,
  forma: FormaConteo.porKilo,
  minimo: 0,
  lotes: [LoteMarca(marca: 'Marca F', cantidad: 4000, precio: 900)],
);

const abasto = Cliente(id: 'c1', nombre: 'Abasto La Esquina');

LineaTicket lineaDe(Producto producto, int gramos, int importe) => LineaTicket(
  productoId: producto.id,
  producto: producto.nombre,
  forma: producto.forma,
  salida: Salida(marca: producto.lotes.single.marca, cantidad: gramos),
  importe: importe,
);

/// Two lines: $12,40 of ground beef and $4,50 of ham, $16,90 in all.
Ticket ticketDeDosLineas() =>
    Ticket([lineaDe(molida, 2000, 1240), lineaDe(jamon, 500, 450)]);

const efectivo5 = [PagoVenta(medio: MedioPago.efectivoDolares, monto: 500)];

/// Real controllers over in-memory repositories, with Bs 887,30 per dollar.
class EscenarioCredito {
  late ControladorExistencias existencias;
  late ControladorMovimientos movimientos;
  late RepositorioVentasEnMemoria ventas;
  late RepositorioAbonosEnMemoria abonos;
  late ControladorClientes clientes;
  late ControladorSalidas salidas;
  late ControladorDevoluciones devoluciones;
  int? tasa = 88730;
  DateTime get ahora => DateTime.now();

  Future<void> preparar() async {
    tasa = 88730;
    existencias = ControladorExistencias(
      RepositorioProductosEnMemoria([molida, jamon]),
    );
    await existencias.cargar();
    movimientos = ControladorMovimientos(
      RepositorioMovimientosEnMemoria(),
      ahora: () => ahora,
    );
    ventas = RepositorioVentasEnMemoria();
    abonos = RepositorioAbonosEnMemoria();
    clientes = ControladorClientes(
      RepositorioClientesEnMemoria([abasto]),
      abonos,
      ventas,
      movimientos: movimientos,
      tasaDeHoy: () => tasa,
      ahora: () => ahora,
    );
    await clientes.cargar();
    salidas = ControladorSalidas(
      existencias,
      movimientos: movimientos,
      ventas: ventas,
      tasaDeHoy: () => tasa,
      clientes: clientes,
    );
    devoluciones = ControladorDevoluciones(
      existencias,
      movimientos,
      clientes: clientes,
    );
  }

  void liberar() {
    devoluciones.dispose();
    salidas.dispose();
    clientes.dispose();
    movimientos.dispose();
    existencias.dispose();
  }

  int cantidadDe(String id) =>
      existencias.productos.firstWhere((p) => p.id == id).cantidad;
}
