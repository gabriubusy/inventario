import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/configuracion/data/almacen_ajustes_respaldo_en_memoria.dart';
import 'package:inventario/features/configuracion/domain/ajustes_respaldo.dart';
import 'package:inventario/features/respaldo/application/controlador_respaldo.dart';
import 'package:inventario/features/respaldo/domain/archivo_respaldo.dart';
import 'package:inventario/features/respaldo/domain/gestor_respaldos.dart';
import 'package:inventario/features/respaldo/domain/resultado_respaldo.dart';
import 'package:inventario/features/respaldo/presentation/acciones_respaldo.dart';
import 'package:inventario/features/respaldo/presentation/aviso_respaldo.dart';
import 'package:inventario/features/respaldo/presentation/seccion_proteccion_respaldo.dart';

class _Gestor implements GestorRespaldos {
  static const String claveDelArchivo = 'la-del-archivo';
  final contrasenasProbadas = <String?>[];
  bool cerrada = false;

  @override
  bool get disponible => true;

  @override
  Future<ResultadoRespaldo> respaldar(
    String carpeta, {
    required DateTime fecha,
    String prefijo = 'inventario',
    String? contrasena,
  }) async => RespaldoGuardado(ruta: '$carpeta/x.inventario', bytes: 1);

  @override
  Future<List<ArchivoRespaldo>> enCarpeta(String carpeta) async => const [];

  @override
  Future<bool> estaProtegido(String archivo) async => true;

  @override
  Future<bool> copiarA(String ruta, String carpeta) async => true;

  @override
  Future<String?> carpetaPredeterminada() async => 'C:/R';

  @override
  Future<void> quitarSobrantes(
    String carpeta, {
    required String prefijo,
    required int conservar,
  }) async {}

  @override
  Future<ResultadoRespaldo> prepararRestauracion(
    String archivo, {
    required DateTime fecha,
    String? contrasena,
    String? contrasenaCopia,
  }) async {
    contrasenasProbadas.add(contrasena);
    if (contrasena == null) return const RespaldoPideContrasena();
    if (contrasena != claveDelArchivo) return const ContrasenaIncorrecta();
    return const RestauracionPreparada(copiaDeAntes: 'antes');
  }

  @override
  void cerrarApp() => cerrada = true;
}

void main() {
  late _Gestor gestor;
  late ControladorRespaldo respaldo;

  Future<void> abrir([
    AjustesRespaldo ajustes = const AjustesRespaldo(),
  ]) async {
    respaldo = ControladorRespaldo(
      gestor,
      AlmacenAjustesRespaldoEnMemoria(ajustes),
    );
    await respaldo.cargar();
  }

  setUp(() => gestor = _Gestor());
  tearDown(() => respaldo.dispose());

  Future<void> montar(WidgetTester tester, Widget hijo) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(body: SingleChildScrollView(child: hijo)),
      ),
    );
    await tester.pump();
  }

  Future<void> escribir(WidgetTester tester, String campo, String texto) =>
      tester.enterText(find.widgetWithText(TextField, campo), texto);

  VoidCallback? alActivar(WidgetTester tester) => tester
      .widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Activar protección'),
      )
      .onPressed;

  group('section', () {
    testWidgets('ticking the box asks for the password twice and warns', (
      tester,
    ) async {
      await abrir();
      await montar(tester, SeccionProteccionRespaldo(respaldo: respaldo));
      expect(find.text('Repetir contraseña'), findsNothing);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(find.text('Repetir contraseña'), findsOneWidget);
      expect(
        find.textContaining('el respaldo no se puede abrir'),
        findsOneWidget,
      );
    });

    testWidgets('it does not activate with a short or mismatched password', (
      tester,
    ) async {
      await abrir();
      await montar(tester, SeccionProteccionRespaldo(respaldo: respaldo));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await escribir(tester, 'Contraseña', 'corta');
      await escribir(tester, 'Repetir contraseña', 'corta');
      await tester.pump();
      expect(alActivar(tester), isNull);
      await escribir(tester, 'Contraseña', 'clave-segura-1');
      await escribir(tester, 'Repetir contraseña', 'clave-segura-2');
      await tester.pump();
      expect(find.text('No coinciden'), findsOneWidget);
      expect(alActivar(tester), isNull);
      expect(respaldo.protegido, isFalse);
    });

    testWidgets('matching passwords activate the protection', (tester) async {
      await abrir();
      await montar(tester, SeccionProteccionRespaldo(respaldo: respaldo));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await escribir(tester, 'Contraseña', 'clave-segura-1');
      await escribir(tester, 'Repetir contraseña', 'clave-segura-1');
      await tester.pump();
      expect(find.text('Coinciden'), findsOneWidget);
      await tester.tap(find.text('Activar protección'));
      // The print is made on another isolate: real time has to pass.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      await tester.pumpAndSettle();
      expect(respaldo.protegido, isTrue);
      expect(find.text('Repetir contraseña'), findsNothing);
    });

    testWidgets('unticking removes the protection', (tester) async {
      await abrir();
      await tester.runAsync(() => respaldo.activarProteccion('clave-segura-1'));
      await montar(tester, SeccionProteccionRespaldo(respaldo: respaldo));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(respaldo.protegido, isFalse);
    });
  });

  group('restoring', () {
    Future<void> restaurar(WidgetTester tester) async {
      await montar(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => restaurarRespaldo(
              context,
              respaldo,
              archivo: 'D:/R/inventario 2026-11-19.inventario',
            ),
            child: const Text('ir'),
          ),
        ),
      );
      await tester.tap(find.text('ir'));
      await tester.pumpAndSettle();
    }

    testWidgets('a protected backup asks for the password', (tester) async {
      await abrir();
      await restaurar(tester);
      expect(find.text('inventario 2026-11-19.inventario'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('a wrong password shows the error and keeps the window', (
      tester,
    ) async {
      await abrir();
      await restaurar(tester);
      await tester.enterText(find.byType(TextField), 'equivocada');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        find.text('Esa contraseña no abre este respaldo. Prueba otra vez.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(gestor.cerrada, isFalse);
    });

    testWidgets('the right password prepares the restore', (tester) async {
      await abrir();
      await restaurar(tester);
      await tester.enterText(find.byType(TextField), _Gestor.claveDelArchivo);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Listo para restaurar'), findsOneWidget);
      expect(gestor.contrasenasProbadas, [_Gestor.claveDelArchivo]);
    });
  });

  group('home notice', () {
    testWidgets('asks for the password when protected backups cannot run', (
      tester,
    ) async {
      await abrir(const AjustesRespaldo(huellaContrasena: 'x'));
      await montar(
        tester,
        AvisoRespaldo(respaldo: respaldo, onRespaldar: () {}),
      );
      expect(
        find.textContaining('Escribe la contraseña de los respaldos'),
        findsOneWidget,
      );
      expect(find.text('Mañana'), findsNothing);
    });

    testWidgets('says nothing when nothing is protected', (tester) async {
      await abrir(AjustesRespaldo(ultimo: DateTime.now()));
      await montar(
        tester,
        AvisoRespaldo(respaldo: respaldo, onRespaldar: () {}),
      );
      expect(find.textContaining('contraseña'), findsNothing);
    });
  });
}
