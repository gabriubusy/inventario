import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recibos/data/almacen_formato_recibo_en_memoria.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/resultado_recibo.dart';

import '../escenario_recibos.dart';

void main() {
  late EscenarioRecibos escenario;
  late ImpresorFalso impresor;
  late AlmacenFormatoReciboEnMemoria almacen;
  late ControladorRecibos recibos;

  setUp(() async {
    escenario = await EscenarioRecibos.crear();
    impresor = ImpresorFalso();
    almacen = AlmacenFormatoReciboEnMemoria();
    recibos = ControladorRecibos(
      impresor: impresor,
      almacen: almacen,
      salidas: escenario.salidas,
      movimientos: escenario.movimientos,
      negocio: () => const DatosNegocio(nombre: 'La Granja'),
    );
  });

  tearDown(() {
    recibos.dispose();
    escenario.cerrar();
  });

  test('prints the last sale in the chosen paper', () async {
    await escenario.cobrar();
    await recibos.cambiarFormato(FormatoRecibo.a5);
    expect(await recibos.imprimirUltima(), isA<ReciboImpreso>());
    final (recibo, formato) = impresor.impresos.single;
    expect(formato, FormatoRecibo.a5);
    expect(recibo.numero, 'V-001');
    expect(recibo.negocio.nombre, 'La Granja');
    expect(recibo.lineas.single.producto, 'Carne molida');
    expect(recibo.total, 1240);
    expect(recibo.vuelto, 760);
  });

  test('has no receipt before any sale or after undoing it', () async {
    expect(await recibos.imprimirUltima(), isA<ReciboSinVenta>());
    await escenario.cobrar();
    await escenario.salidas.deshacer();
    expect(await recibos.imprimirUltima(), isA<ReciboSinVenta>());
    expect(impresor.impresos, isEmpty);
  });

  test('reports a closed print dialog as cancelled', () async {
    await escenario.cobrar();
    impresor.imprime = false;
    expect(await recibos.imprimirUltima(), isA<ReciboCancelado>());
  });

  test('prints any sale by its ticket id', () async {
    await escenario.cobrar();
    final id = escenario.movimientos.todos.single.ventaId!;
    expect(await recibos.imprimirVenta(id), isA<ReciboImpreso>());
    expect(await recibos.imprimirVenta('no-existe'), isA<ReciboSinVenta>());
  });

  test('remembers the paper between sessions', () async {
    await recibos.cambiarFormato(FormatoRecibo.a5);
    expect(await almacen.leer(), FormatoRecibo.a5);
    final otro = ControladorRecibos(
      impresor: impresor,
      almacen: almacen,
      salidas: escenario.salidas,
      movimientos: escenario.movimientos,
    );
    addTearDown(otro.dispose);
    await otro.cargar();
    expect(otro.formato, FormatoRecibo.a5);
  });
}
