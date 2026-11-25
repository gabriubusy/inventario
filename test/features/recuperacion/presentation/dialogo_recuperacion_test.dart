import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/autenticacion/application/controlador_sesion.dart';
import 'package:inventario/features/autenticacion/application/estado_sesion.dart';
import 'package:inventario/features/autenticacion/data/almacen_sesion_en_memoria.dart';
import 'package:inventario/features/autenticacion/data/repositorio_autenticacion_en_memoria.dart';
import 'package:inventario/features/autenticacion/domain/pin.dart';
import 'package:inventario/features/autenticacion/domain/usuario.dart';
import 'package:inventario/features/autenticacion/presentation/entrada_pin.dart';
import 'package:inventario/features/autenticacion/presentation/teclado_pin.dart';
import 'package:inventario/features/configuracion/application/controlador_negocio.dart';
import 'package:inventario/features/configuracion/data/repositorio_negocio_en_memoria.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/recuperacion/data/enviador_correo_en_memoria.dart';

void main() {
  late ControladorSesion sesion;
  late ControladorNegocio negocio;
  late EnviadorCorreoEnMemoria enviador;
  late ControladorRecuperacion recuperacion;

  setUp(() async {
    sesion = ControladorSesion(
      RepositorioAutenticacionEnMemoria((
        usuario: const Usuario(id: '1', nombre: 'Ana'),
        pin: Pin.tryParse('1234')!,
      )),
      AlmacenSesionEnMemoria(),
    );
    negocio = ControladorNegocio(
      RepositorioNegocioEnMemoria(
        const DatosNegocio(correoRecuperacion: 'tienda@correo.com'),
      ),
    );
    await negocio.cargar();
    enviador = EnviadorCorreoEnMemoria();
    recuperacion = ControladorRecuperacion(enviador, negocio);
  });

  tearDown(() => sesion.dispose());

  Future<void> mostrar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.claro(),
        home: Scaffold(
          body: EntradaPin(controlador: sesion, recuperacion: recuperacion),
        ),
      ),
    );
  }

  Future<void> teclear(
    WidgetTester tester,
    Finder dentroDe,
    String digitos,
  ) async {
    for (final digito in digitos.split('')) {
      await tester.tap(
        find.descendant(
          of: dentroDe,
          matching: find.widgetWithText(OutlinedButton, digito),
        ),
      );
      await tester.pump();
    }
  }

  testWidgets('the link opens the flow and sends a code', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('¿Olvidaste tu PIN?'));
    await tester.pump();
    await tester.pump();
    expect(enviador.vecesEnviado, 1);
    expect(find.text('Escribe el código que llegó por correo'), findsOneWidget);
  });

  testWidgets('a wrong code is refused and does not let through', (
    tester,
  ) async {
    await mostrar(tester);
    await tester.tap(find.text('¿Olvidaste tu PIN?'));
    await tester.pump();
    await tester.pump();

    final tablero = find.byType(TecladoPin).last;
    await teclear(tester, tablero, '000000');
    await tester.pump();

    expect(find.text('Código incorrecto.'), findsOneWidget);
    expect(find.text('Escribe el código que llegó por correo'), findsOneWidget);
  });

  testWidgets(
    'the right code lets you set a new PIN, which then logs in with it',
    (tester) async {
      await mostrar(tester);
      await tester.tap(find.text('¿Olvidaste tu PIN?'));
      await tester.pump();
      await tester.pump();

      final codigo = enviador.ultimoCodigo!;
      final tablero = find.byType(TecladoPin).last;
      await teclear(tester, tablero, codigo);
      await tester.pump();

      expect(find.text('Escribe el nuevo PIN'), findsOneWidget);
      await teclear(tester, tablero, '4826');
      expect(find.text('Repite el nuevo PIN'), findsOneWidget);
      await teclear(tester, tablero, '4826');
      await tester.tap(
        find.descendant(
          of: tablero,
          matching: find.widgetWithText(FilledButton, 'Guardar'),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('PIN cambiado'), findsOneWidget);
      expect(sesion.estado, isA<SesionAbierta>());
    },
  );
}
