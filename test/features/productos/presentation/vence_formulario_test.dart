import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/application/gestor_fotos.dart';
import 'package:inventario/features/productos/data/almacen_imagenes_en_memoria.dart';
import 'package:inventario/features/productos/data/repositorio_productos_en_memoria.dart';
import 'package:inventario/features/productos/domain/producto.dart';
import 'package:inventario/features/productos/presentation/dialogo_nuevo_producto.dart';

void main() {
  late ControladorExistencias controlador;

  setUp(() async {
    controlador = ControladorExistencias(
      RepositorioProductosEnMemoria(const []),
    );
    await controlador.cargar();
  });

  tearDown(() => controlador.dispose());

  Future<void> abrir(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                mostrarDialogoNuevoProducto(
                  context,
                  controlador,
                  fotos: GestorFotos(AlmacenImagenesEnMemoria()),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Finder campo(String etiqueta) => find.widgetWithText(TextFormField, etiqueta);

  Future<void> llenar(WidgetTester tester, String fecha) async {
    await tester.enterText(campo('Nombre').first, 'Queso');
    await tester.enterText(campo('Marca'), 'Don Amando');
    await tester.enterText(campo('Hay'), '10');
    await tester.enterText(campo('Vence (opcional)'), fecha);
    await tester.pump();
  }

  Future<void> crear(WidgetTester tester) async {
    final boton = find.widgetWithText(FilledButton, 'Crear');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  Producto? creado() =>
      controlador.productos.where((p) => p.nombre == 'Queso').firstOrNull;

  testWidgets('a typed date is saved on the brand and shows its days', (
    tester,
  ) async {
    await abrir(tester);
    final en6 = DateTime.now().add(const Duration(days: 6));
    final texto =
        '${en6.day.toString().padLeft(2, '0')}'
        '${en6.month.toString().padLeft(2, '0')}${en6.year}';
    await llenar(tester, texto);
    expect(find.text('Vence en 6 días'), findsOneWidget);
    await crear(tester);
    expect(
      creado()?.lotes.single.vence,
      DateTime(en6.year, en6.month, en6.day),
    );
  });

  testWidgets('leaving it empty means the goods do not expire', (tester) async {
    await abrir(tester);
    await llenar(tester, '');
    expect(find.text('Vacío = no vence'), findsOneWidget);
    await crear(tester);
    expect(creado()?.lotes.single.vence, isNull);
  });

  testWidgets('a date that does not exist blocks saving', (tester) async {
    await abrir(tester);
    await llenar(tester, '31/02/2027');
    await crear(tester);
    expect(find.text('Fecha no válida'), findsOneWidget);
    expect(creado(), isNull);
  });
}
