import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/inicio/presentation/enlaces_cabecera.dart';

void main() {
  late List<String> pulsados;

  setUp(() => pulsados = []);

  Future<void> mostrar(WidgetTester tester) async {
    await tester.pumpWidget(
      MenuApp(
        child: MaterialApp(
          theme: TemaApp.claro(),
          home: _Inicio(
            enlaces: [
              (
                texto: 'Clientes',
                atajo: 'Ctrl+U',
                onPressed: () => pulsados.add('Clientes'),
              ),
              (
                texto: 'Reportes',
                atajo: 'F12',
                onPressed: () => pulsados.add('Reportes'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir otra pantalla'));
    await tester.pumpAndSettle();
  }

  testWidgets('another screen opens the same menu as the home screen', (
    tester,
  ) async {
    await mostrar(tester);
    expect(find.text('Otra pantalla'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Clientes'), findsOneWidget);
    expect(find.text('Reportes'), findsOneWidget);
  });

  testWidgets('choosing from the menu goes home and runs the action', (
    tester,
  ) async {
    await mostrar(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reportes'));
    await tester.pumpAndSettle();
    expect(pulsados, ['Reportes']);
    // Back on the home screen: screens do not stack up.
    expect(find.text('Otra pantalla'), findsNothing);
    expect(find.text('Abrir otra pantalla'), findsOneWidget);
  });

  testWidgets('a screen on its own has no menu', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: TemaApp.claro(), home: const _Otra()),
    );
    expect(find.byIcon(Icons.menu), findsNothing);
  });
}

/// Stands in for the home screen: it fills the menu and pushes another one.
class _Inicio extends StatefulWidget {
  const _Inicio({required this.enlaces});

  final List<EnlaceCabecera> enlaces;

  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MenuApp.de(context)?.enlaces = () => widget.enlaces;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    drawer: cajonDeLaApp(context),
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const _Otra())),
        child: const Text('Abrir otra pantalla'),
      ),
    ),
  );
}

class _Otra extends StatelessWidget {
  const _Otra();

  @override
  Widget build(BuildContext context) => Scaffold(
    drawer: cajonDeLaApp(context),
    appBar: AppBar(
      leading: const MenuYVolver(),
      leadingWidth: MenuYVolver.ancho,
      title: const Text('Otra pantalla'),
    ),
    body: const SizedBox.shrink(),
  );
}
