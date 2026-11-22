import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/ajustes/application/controlador_ajustes.dart';
import 'package:inventario/features/ajustes/presentation/dialogo_ajuste.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/clientes/data/repositorio_abonos_en_memoria.dart';
import 'package:inventario/features/clientes/data/repositorio_clientes_en_memoria.dart';
import 'package:inventario/features/clientes/presentation/pantalla_clientes.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/compras/data/repositorio_compras_en_memoria.dart';
import 'package:inventario/features/compras/presentation/dialogo_pedido_sugerido.dart';
import 'package:inventario/features/conteo/application/controlador_conteo.dart';
import 'package:inventario/features/conteo/presentation/pantalla_conteo.dart';
import 'package:inventario/features/entradas/application/controlador_entradas.dart';
import 'package:inventario/features/entradas/domain/entrada.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/gastos/data/repositorio_gastos_en_memoria.dart';
import 'package:inventario/features/incidencias/application/controlador_incidencias.dart';
import 'package:inventario/features/incidencias/data/repositorio_incidencias_en_memoria.dart';
import 'package:inventario/features/inicio/presentation/pantalla_inicio.dart';
import 'package:inventario/features/kardex/presentation/pantalla_kardex.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/movimientos/data/repositorio_movimientos_en_memoria.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/application/controlador_lista_productos.dart';
import 'package:inventario/features/productos/application/gestor_fotos.dart';
import 'package:inventario/features/productos/data/almacen_imagenes_en_memoria.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/productos/presentation/dialogo_nuevo_producto.dart';
import 'package:inventario/features/productos/presentation/pantalla_productos.dart';
import 'package:inventario/features/proveedores/application/controlador_proveedores.dart';
import 'package:inventario/features/proveedores/data/repositorio_proveedores_en_memoria.dart';
import 'package:inventario/features/proveedores/domain/proveedor.dart';
import 'package:inventario/features/proveedores/presentation/pantalla_proveedores.dart';
import 'package:inventario/features/salidas/application/controlador_devoluciones.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';
import 'package:inventario/features/salidas/domain/salida.dart';
import 'package:inventario/features/salidas/presentation/dialogo_salida.dart';
import 'package:inventario/features/salidas/presentation/dialogo_ventas_hoy.dart';
import 'package:inventario/features/tasa/application/controlador_tasa.dart';
import 'package:inventario/features/tasa/data/almacen_tasa_en_memoria.dart';
import 'package:inventario/features/tasa/domain/fuente_tasa.dart';
import 'package:inventario/features/tasa/presentation/dialogo_tasa.dart';

class _FuenteFija implements FuenteTasa {
  const _FuenteFija(this._respuesta);

  final ResultadoConsultaTasa _respuesta;

  @override
  Future<ResultadoConsultaTasa> consultar() async => _respuesta;
}

void main() {
  late ControladorExistencias controlador;
  late ControladorProveedores proveedores;
  late ControladorTasa tasa;
  late ControladorEntradas entradas;
  late ControladorSalidas salidas;
  late ControladorMovimientos movimientos;
  var bloqueos = 0;
  var cambiosPin = 0;

  setUp(() async {
    tasa = ControladorTasa(AlmacenTasaEnMemoria());
    controlador = ControladorExistencias(
      RepositorioProductosEnMemoria([
        const Producto(
          id: '1',
          nombre: 'Bistec de res',
          categoria: Categoria.carnes,
          forma: FormaConteo.porKilo,
          minimo: 8000,
          lotes: [LoteMarca(marca: 'Propia', cantidad: 18500)],
        ),
        const Producto(
          id: '2',
          nombre: 'Jamón de pierna',
          categoria: Categoria.embutidos,
          forma: FormaConteo.piezasYKilos,
          minimo: 5,
          lotes: [
            LoteMarca(
              marca: 'Marca F',
              piezas: 3,
              piezaAbierta: true,
              cantidad: 16400,
            ),
          ],
        ),
        const Producto(
          id: '3',
          nombre: 'Queso guayanés',
          categoria: Categoria.quesos,
          forma: FormaConteo.piezasYKilos,
          minimo: 3,
        ),
      ]),
    );
    await controlador.cargar();
    proveedores = ControladorProveedores(
      RepositorioProveedoresEnMemoria(const [
        Proveedor(id: 'v1', nombre: 'Distribuidora 1'),
      ]),
      controlador,
    );
    await proveedores.cargar();
    entradas = ControladorEntradas(controlador);
    movimientos = ControladorMovimientos(RepositorioMovimientosEnMemoria());
    salidas = ControladorSalidas(controlador, movimientos: movimientos);
    bloqueos = 0;
    cambiosPin = 0;
  });

  tearDown(() {
    controlador.dispose();
    proveedores.dispose();
  });

  Future<void> mostrar(
    WidgetTester tester, {
    Size ventana = const Size(1280, 900),
  }) async {
    await tester.binding.setSurfaceSize(ventana);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: PantallaInicio(
          controlador: controlador,
          proveedores: proveedores,
          entradas: entradas,
          salidas: salidas,
          incidencias: ControladorIncidencias(
            RepositorioIncidenciasEnMemoria(),
            controlador,
          ),
          movimientos: movimientos,
          compras: ControladorCompras(
            RepositorioComprasEnMemoria(),
            controlador,
          ),
          gastos: ControladorGastos(RepositorioGastosEnMemoria()),
          caja: ControladorCaja(
            RepositorioCajasEnMemoria(),
            RepositorioVentasEnMemoria(),
          ),
          ajustes: ControladorAjustes(controlador, movimientos: movimientos),
          conteo: ControladorConteo(controlador, movimientos: movimientos),
          devoluciones: ControladorDevoluciones(controlador, movimientos),
          listaProductos: ControladorListaProductos(controlador),
          tasa: tasa,
          fotos: GestorFotos(AlmacenImagenesEnMemoria()),
          onBloquear: () => bloqueos++,
          onCambiarPin: () => cambiosPin++,
          clientes: ControladorClientes(
            RepositorioClientesEnMemoria(),
            RepositorioAbonosEnMemoria(),
            RepositorioVentasEnMemoria(),
          ),
        ),
      ),
    );
  }

  Future<void> pulsarConControl(
    WidgetTester tester,
    LogicalKeyboardKey tecla,
  ) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(tecla);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  testWidgets('no stock cards on the home screen', (tester) async {
    await mostrar(tester);
    expect(find.text('Existencias'), findsNothing);
  });

  testWidgets('a banner names what is sold out and what runs low', (
    tester,
  ) async {
    await mostrar(tester);
    expect(
      find.text('No tienes Queso guayanés · tienes poco Jamón de pierna.'),
      findsOneWidget,
    );
  });

  testWidgets('Ctrl+U opens the customers and what they owe', (tester) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyU);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaClientes), findsOneWidget);
  });

  testWidgets('Ctrl+K opens Productos to search there', (tester) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaProductos), findsOneWidget);
  });

  testWidgets('a sale shows up in the latest sales and the day total', (
    tester,
  ) async {
    await mostrar(tester);
    expect(find.text('Aún no hay ventas hoy. Registra una con F1.'), findsOne);
    await tester.runAsync(
      () =>
          salidas.registrar('1', const Salida(marca: 'Propia', cantidad: 2000)),
    );
    await tester.pump();
    expect(find.text('Bistec de res'), findsWidgets);
    expect(find.text('Propia · 2 kg'), findsOneWidget);
    expect(find.text('2 kg'), findsOneWidget);
  });

  testWidgets('sold-out products are listed to restock', (tester) async {
    await mostrar(tester);
    final reponer = find.ancestor(
      of: find.text('Hay que reponer'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: reponer.last, matching: find.text('Queso guayanés')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: reponer.last, matching: find.text('Bistec de res')),
      findsNothing,
    );
  });

  testWidgets('F1 opens the sale window', (tester) async {
    await tester.runAsync(() => tasa.guardar(88730));
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoSalida), findsOneWidget);
  });

  testWidgets('entering without today\'s rate asks for it once', (
    tester,
  ) async {
    await tester.runAsync(tasa.cargar);
    await mostrar(tester);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoTasa), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoTasa), findsNothing);
  });

  testWidgets('F1 without today\'s rate asks for it before selling', (
    tester,
  ) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoTasa), findsOneWidget);
    expect(find.byType(DialogoSalida), findsNothing);
  });

  testWidgets('F3 opens the merma window', (tester) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoAjuste), findsOneWidget);
  });

  testWidgets('F9 opens the physical count and Esc comes back', (tester) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f9);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaConteo), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaConteo), findsNothing);
  });

  testWidgets('F8 opens the kardex on the product search', (tester) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f8);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaKardex), findsOneWidget);
  });

  testWidgets('Ctrl+Z undoes the last sale, not an older entry', (
    tester,
  ) async {
    await mostrar(tester);
    final jamon = controlador.productos.firstWhere((p) => p.id == '2');
    await entradas.registrar(
      '2',
      const Entrada(marca: 'Marca F', piezas: 1, cantidad: 4000),
    );
    await salidas.registrar('1', const Salida(marca: 'Propia', cantidad: 500));
    await pulsarConControl(tester, LogicalKeyboardKey.keyZ);
    await tester.pumpAndSettle();
    expect(find.text('Salida deshecha'), findsOneWidget);
    expect(
      controlador.productos.firstWhere((p) => p.id == '1').cantidad,
      18500,
    );
    expect(
      controlador.productos.firstWhere((p) => p.id == '2').piezas,
      jamon.piezas + 1,
    );
  });

  testWidgets('Ctrl+R opens the rate calculator', (tester) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyR);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Bolívares'), findsOneWidget);
  });

  testWidgets('the menu button opens the side menu with every screen', (
    tester,
  ) async {
    await mostrar(tester, ventana: const Size(920, 760));
    await tester.tap(find.byTooltip('Menú'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    // A short window scrolls the menu to its last entries.
    await tester.drag(find.byType(Drawer), const Offset(0, -240));
    await tester.pumpAndSettle();
    // Changing the PIN lives in Configuración, not in the menu.
    expect(find.text('Cambiar PIN'), findsNothing);
    await tester.ensureVisible(find.text('Bloquear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloquear'));
    await tester.pumpAndSettle();
    expect(bloqueos, 1);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('a laptop keeps the till and expenses in view', (tester) async {
    await mostrar(tester, ventana: const Size(1366, 760));
    expect(find.text('Caja'), findsOneWidget);
    expect(find.text('Gasto'), findsOneWidget);
    expect(find.byTooltip('Menú'), findsOneWidget);
  });

  testWidgets('Ctrl+L locks the session', (tester) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyL);
    expect(bloqueos, 1);
  });

  testWidgets('Ctrl+Shift+L changes the PIN instead of locking', (
    tester,
  ) async {
    await mostrar(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(cambiosPin, 1);
    expect(bloqueos, 0);
  });

  testWidgets('F7 opens the day\'s sales', (tester) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f7);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoVentasHoy), findsOneWidget);
  });

  testWidgets('F5 opens the suppliers and Esc comes back', (tester) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaProveedores), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaProveedores), findsNothing);
    expect(find.byType(PantallaInicio), findsOneWidget);
  });

  testWidgets("the header shows today's BCV rate and how much it moved", (
    tester,
  ) async {
    tasa = ControladorTasa(
      AlmacenTasaEnMemoria(),
      fuente: const _FuenteFija(TasaObtenida(88623, anterior: 88475)),
    );
    await tasa.actualizarDesdeInternet();
    await mostrar(tester);
    expect(find.text('BCV hoy'), findsOneWidget);
    expect(find.text('1 \$ = 886,23 Bs'), findsOneWidget);
    expect(find.text('0,17 %'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
  });

  testWidgets('without internet the rate can be typed in with Ctrl+T', (
    tester,
  ) async {
    tasa = ControladorTasa(
      AlmacenTasaEnMemoria(),
      fuente: const _FuenteFija(TasaNoDisponible()),
    );
    await tasa.actualizarDesdeInternet();
    await mostrar(tester);
    expect(find.textContaining('¿sin internet?'), findsOneWidget);

    await pulsarConControl(tester, LogicalKeyboardKey.keyT);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Bolívares por 1 dólar'),
      '890',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Tasa de hoy'), findsOneWidget);
    expect(find.text('1 \$ = 890,00 Bs'), findsOneWidget);
    expect(find.textContaining('¿sin internet?'), findsNothing);
  });

  testWidgets('F4 opens the products and Esc comes back', (tester) async {
    await mostrar(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.f4);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaProductos), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(PantallaProductos), findsNothing);
  });

  testWidgets('Ctrl+N opens the new product window', (tester) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyN);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoNuevoProducto), findsOneWidget);
  });

  testWidgets('F2 and Armar pedido open the restock order already built', (
    tester,
  ) async {
    await mostrar(tester);
    expect(controlador.porReponer, isNotEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoPedidoSugerido), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Armar pedido'));
    await tester.pumpAndSettle();
    expect(find.byType(DialogoPedidoSugerido), findsOneWidget);
  });

  testWidgets('home shortcuts stay quiet while the window is open', (
    tester,
  ) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyN);
    await tester.pumpAndSettle();
    await pulsarConControl(tester, LogicalKeyboardKey.keyN);
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    await tester.pumpAndSettle();
    expect(find.byType(DialogoNuevoProducto), findsOneWidget);
    expect(find.text('Próximamente: Registrar merma'), findsNothing);
  });

  testWidgets('Ctrl+E opens how the day ended and Esc comes back', (
    tester,
  ) async {
    await mostrar(tester);
    await pulsarConControl(tester, LogicalKeyboardKey.keyE);
    await tester.pumpAndSettle();
    expect(find.text('Cómo terminó el día'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Cómo terminó el día'), findsNothing);
  });
}
