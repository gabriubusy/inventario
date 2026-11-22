import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/data/repositorio_boveda_en_memoria.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/cierre_dia/application/controlador_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/application/reporte_del_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/data/repositorio_compras_en_memoria.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/gastos/data/repositorio_gastos_en_memoria.dart';
import 'package:inventario/features/gastos/domain/categoria_gasto.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';

void main() {
  late ControladorCaja caja;
  late ControladorBoveda boveda;
  late ControladorGastos gastos;
  late ControladorCierreDia cierre;

  setUp(() {
    final existencias = ControladorExistencias(
      RepositorioProductosEnMemoria([]),
    );
    final movimientos = ControladorMovimientos(
      RepositorioMovimientosEnMemoria(),
    );
    caja = ControladorCaja(
      RepositorioCajasEnMemoria(),
      RepositorioVentasEnMemoria(),
    );
    boveda = ControladorBoveda(RepositorioBovedaEnMemoria());
    gastos = ControladorGastos(RepositorioGastosEnMemoria());
    cierre = ControladorCierreDia(
      caja: caja,
      movimientos: movimientos,
      compras: ControladorCompras(RepositorioComprasEnMemoria(), existencias),
      gastos: gastos,
      existencias: existencias,
      aBolivares: (_) => null,
      boveda: boveda,
    );
  });

  tearDown(() => cierre.dispose());

  test('an open till is amber and closing it turns the line green', () async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    final antes = cierre.resumen.filas.firstWhere(
      (f) => f.titulo.startsWith('Caja'),
    );
    expect(antes.semaforo, Semaforo.ambar);
    await caja.cerrar({MedioPago.efectivoDolares: 2000});
    final despues = cierre.resumen.filas.firstWhere(
      (f) => f.titulo.startsWith('Caja'),
    );
    expect(despues.semaforo, Semaforo.verde);
    expect(despues.estado, 'Cuadra');
  });

  test('a till counted short today is red', () async {
    await caja.abrir(fondoDolares: 2000, fondoBolivares: 0);
    await caja.cerrar({MedioPago.efectivoDolares: 1900});
    final fila = cierre.resumen.filas.firstWhere(
      (f) => f.titulo.startsWith('Caja'),
    );
    expect(fila.semaforo, Semaforo.rojo);
  });

  test('an open vault period is amber until it is counted', () async {
    await boveda.abrir({MedioPago.efectivoDolares: 5000});
    Semaforo luz() => cierre.resumen.filas
        .firstWhere((f) => f.titulo.startsWith('Bóveda'))
        .semaforo;
    expect(luz(), Semaforo.ambar);
    await boveda.cerrar({MedioPago.efectivoDolares: 5000});
    expect(luz(), Semaforo.verde);
  });

  test('spending counts only today\'s expenses, not incomes', () async {
    await gastos.registrar(
      categoria: CategoriaGasto.sueldos,
      medio: MedioPago.efectivoDolares,
      monto: 4000,
    );
    await gastos.registrar(
      categoria: CategoriaGasto.aporteDueno,
      medio: MedioPago.efectivoDolares,
      monto: 9900,
    );
    final fila = cierre.resumen.filas.firstWhere(
      (f) => f.titulo.startsWith('Gastos'),
    );
    expect(fila.valor, r'$ 40,00');
    expect(fila.detalle, r'1 gasto · nómina $ 40,00');
  });

  test('tells its listeners when something it depends on changes', () async {
    var avisos = 0;
    cierre.addListener(() => avisos++);
    await caja.abrir(fondoDolares: 0, fondoBolivares: 0);
    expect(avisos, greaterThan(0));
  });

  test('the printable report has one row per line of the summary', () {
    final resumen = cierre.resumen;
    final reporte = reporteDelCierre(resumen);
    expect(reporte.filas, hasLength(resumen.filas.length));
    expect(reporte.columnas, ['Concepto', 'Estado', 'Detalle']);
  });
}
