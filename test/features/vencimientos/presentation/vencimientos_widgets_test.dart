import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/categoria.dart';
import 'package:inventario/features/productos/domain/forma_conteo.dart';
import 'package:inventario/features/productos/domain/lote_marca.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/vencimientos/presentation/aviso_vencimientos.dart';
import 'package:inventario/features/vencimientos/presentation/lista_por_vencer.dart';
import 'package:inventario/features/vencimientos/presentation/pista_vencimiento_venta.dart';

void main() {
  final hoy = DateTime(2026, 11, 22, 10);
  DateTime en(int dias) => DateTime(2026, 11, 22 + dias);

  Producto queso(List<LoteMarca> lotes) => Producto(
    id: 'q',
    nombre: 'Queso blanco',
    categoria: Categoria.carnes,
    forma: FormaConteo.porKilo,
    minimo: 1000,
    lotes: lotes,
  );

  Future<ControladorExistencias> cargar(List<Producto> productos) async {
    final controlador = ControladorExistencias(
      RepositorioProductosEnMemoria(productos),
    );
    await controlador.cargar();
    addTearDown(controlador.dispose);
    return controlador;
  }

  Future<void> montar(WidgetTester tester, Widget hijo) => tester.pumpWidget(
    MaterialApp(
      theme: TemaApp.claro(),
      home: Scaffold(body: SingleChildScrollView(child: hijo)),
    ),
  );

  group('AvisoVencimientos', () {
    testWidgets('counts what expires soon and offers Productos', (
      tester,
    ) async {
      final controlador = await cargar([
        queso([
          const LoteMarca(marca: 'A', cantidad: 5000),
          LoteMarca(marca: 'B', cantidad: 5000, vence: en(2)),
          LoteMarca(marca: 'C', cantidad: 5000, vence: en(6)),
          LoteMarca(marca: 'D', cantidad: 5000, vence: en(20)),
        ]),
      ]);
      var abierto = 0;
      await montar(
        tester,
        AvisoVencimientos(
          existencias: controlador,
          onVer: () => abierto++,
          ahora: () => hoy,
        ),
      );
      expect(find.textContaining('Vence pronto'), findsOneWidget);
      expect(find.textContaining('1 lote vence en 3 días o menos'), findsOne);
      expect(find.textContaining('1 lote más vence esta semana'), findsOne);
      await tester.tap(find.text('Ver en Productos'));
      expect(abierto, 1);
    });

    testWidgets('says what already expired', (tester) async {
      final controlador = await cargar([
        queso([LoteMarca(marca: 'A', cantidad: 5000, vence: en(-1))]),
      ]);
      await montar(
        tester,
        AvisoVencimientos(
          existencias: controlador,
          onVer: () {},
          ahora: () => hoy,
        ),
      );
      expect(find.textContaining('1 lote ya venció'), findsOneWidget);
    });

    testWidgets('shows nothing when only far-off dates or none exist', (
      tester,
    ) async {
      final controlador = await cargar([
        queso([
          const LoteMarca(marca: 'A', cantidad: 5000),
          LoteMarca(marca: 'B', cantidad: 5000, vence: en(20)),
          LoteMarca(marca: 'C', cantidad: 0, vence: en(1)),
        ]),
      ]);
      await montar(
        tester,
        AvisoVencimientos(
          existencias: controlador,
          onVer: () {},
          ahora: () => hoy,
        ),
      );
      expect(find.byType(Text), findsNothing);
    });
  });

  group('ControladorExistencias.porVencer', () {
    test('is recalculated when the day changes', () async {
      final controlador = await cargar([
        queso([LoteMarca(marca: 'A', cantidad: 5000, vence: en(2))]),
      ]);
      expect(controlador.porVencer(hoy).single.dias, 2);
      expect(controlador.porVencer(en(1)).single.dias, 1);
    });

    test('is recalculated when a product is saved with another date', () async {
      final controlador = await cargar([
        queso([LoteMarca(marca: 'A', cantidad: 5000, vence: en(2))]),
      ]);
      expect(controlador.porVencer(hoy), hasLength(1));
      await controlador.borrarProducto('q');
      expect(controlador.porVencer(hoy), isEmpty);
    });
  });

  group('ListaPorVencer', () {
    testWidgets('lists the lots with date, days left and stock', (
      tester,
    ) async {
      final controlador = await cargar([
        queso([
          LoteMarca(marca: 'Don Amando', cantidad: 14200, vence: en(6)),
          LoteMarca(marca: 'Frigo', cantidad: 6000, vence: en(-1)),
        ]),
      ]);
      await montar(
        tester,
        ListaPorVencer(lotes: controlador.porVencer(hoy), hoy: hoy),
      );
      expect(find.text('Por vencer'), findsOneWidget);
      expect(find.textContaining('Frigo'), findsOneWidget);
      expect(find.text('Vencido'), findsOneWidget);
      expect(find.text('6 días'), findsOneWidget);
      expect(find.text('28 nov'), findsOneWidget);
      expect(find.text('14,2 kg'), findsOneWidget);
    });
  });

  group('PistaVencimientoVenta', () {
    final dosMarcas = queso([
      LoteMarca(marca: 'Don Amando', cantidad: 14200, vence: en(5)),
      LoteMarca(marca: 'Frigo', cantidad: 6000, vence: en(30)),
    ]);

    testWidgets('tells the chosen brand expires first', (tester) async {
      await montar(
        tester,
        PistaVencimientoVenta(
          producto: dosMarcas,
          lote: 0,
          modo: null,
          hoy: hoy,
        ),
      );
      expect(find.textContaining('Esta vence primero · 5 días'), findsOne);
    });

    testWidgets('tells another brand expires first', (tester) async {
      await montar(
        tester,
        PistaVencimientoVenta(
          producto: dosMarcas,
          lote: 1,
          modo: null,
          hoy: hoy,
        ),
      );
      expect(find.textContaining('Otra vence primero · 5 días'), findsOne);
      expect(find.textContaining('Don Amando'), findsOneWidget);
    });
  });
}
