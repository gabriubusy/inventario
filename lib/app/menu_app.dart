import 'package:flutter/material.dart';
import 'package:inventario/features/inicio/presentation/enlaces_cabecera.dart';
import 'package:inventario/features/inicio/presentation/menu_lateral.dart';

/// Where the home screen leaves its links so any other screen can open the
/// same side menu. Read when the menu opens, never watched.
class EnlacesDeLaApp {
  List<EnlaceCabecera> Function()? _enlaces;

  // ignore: avoid_setters_without_getters
  set enlaces(List<EnlaceCabecera> Function()? enlaces) => _enlaces = enlaces;

  List<EnlaceCabecera> get lista => _enlaces?.call() ?? const [];

  bool get hayMenu => _enlaces != null;
}

/// Puts the app's menu within reach of every screen, pushed ones included
/// (it sits above the navigator, so routes inherit it).
class MenuApp extends StatefulWidget {
  const MenuApp({super.key, required this.child});

  final Widget child;

  static EnlacesDeLaApp? de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MenuHeredado>()?.enlaces;

  @override
  State<MenuApp> createState() => _MenuAppState();
}

class _MenuAppState extends State<MenuApp> {
  final _enlaces = EnlacesDeLaApp();

  @override
  Widget build(BuildContext context) =>
      _MenuHeredado(enlaces: _enlaces, child: widget.child);
}

class _MenuHeredado extends InheritedWidget {
  const _MenuHeredado({required this.enlaces, required super.child});

  final EnlacesDeLaApp enlaces;

  @override
  bool updateShouldNotify(_MenuHeredado anterior) => false;
}

/// The drawer for a screen's `Scaffold`; null where there is no menu yet,
/// so a screen shown on its own (in tests) stays as it was.
Widget? cajonDeLaApp(BuildContext context) {
  final enlaces = MenuApp.de(context);
  if (enlaces == null || !enlaces.hayMenu) return null;
  return MenuLateral(enlaces: enlaces.lista);
}

/// Hamburger for the screens that draw their own header bar; nothing when
/// the screen has no menu.
class BotonMenuApp extends StatelessWidget {
  const BotonMenuApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Scaffold.of(context).hasDrawer) return const SizedBox.shrink();
    return IconButton(
      onPressed: Scaffold.of(context).openDrawer,
      icon: const Icon(Icons.menu),
      tooltip: 'Menú',
    );
  }
}

/// Leading of an `AppBar` screen: the menu and the way back, because the
/// drawer alone would take the place of the back button.
class MenuYVolver extends StatelessWidget {
  const MenuYVolver({super.key});

  /// Room for the two buttons; the default leaves room for one.
  static const ancho = 96.0;

  @override
  Widget build(BuildContext context) {
    final conMenu = Scaffold.of(context).hasDrawer;
    final conVolver = Navigator.of(context).canPop();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (conMenu) const BotonMenuApp(),
        if (conVolver) const BackButton(),
      ],
    );
  }
}
