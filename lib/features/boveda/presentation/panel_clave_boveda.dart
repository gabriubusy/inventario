import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/autenticacion/presentation/aviso_error.dart';
import 'package:inventario/features/autenticacion/presentation/indicador_pin.dart';
import 'package:inventario/features/autenticacion/presentation/teclado_pin.dart';
import 'package:inventario/features/autenticacion/presentation/teclas_pin.dart';
import 'package:inventario/features/boveda/application/controlador_acceso_boveda.dart';
import 'package:inventario/features/boveda/application/estado_acceso_boveda.dart';
import 'package:inventario/features/boveda/domain/clave_boveda.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/recuperacion/presentation/dialogo_recuperacion.dart';

/// Asks for the vault's password, or makes it the first time (typed twice).
/// Takes digits from the keyboard as well as from the pad.
class PanelClaveBoveda extends StatefulWidget {
  const PanelClaveBoveda({super.key, required this.acceso, this.recuperacion});

  static const _ancho = 320.0;

  final ControladorAccesoBoveda acceso;

  /// Recovering a forgotten vault password by email; the link is hidden
  /// without it.
  final ControladorRecuperacion? recuperacion;

  @override
  State<PanelClaveBoveda> createState() => _PanelClaveBovedaState();
}

class _PanelClaveBovedaState extends State<PanelClaveBoveda> {
  var _digitos = '';

  /// The first typing while setting the password, kept to compare.
  String? _primera;
  var _noCoinciden = false;
  Timer? _cuenta;

  bool get _creando => widget.acceso.estado is BovedaSinClave;
  bool get _verificando => widget.acceso.estado is BovedaVerificando;
  bool get _esperando => widget.acceso.esperaRestante > Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.acceso.addListener(_revisarEspera);
  }

  @override
  void dispose() {
    _cuenta?.cancel();
    widget.acceso.removeListener(_revisarEspera);
    super.dispose();
  }

  /// A wait counts down on screen, so the second left is visible.
  void _revisarEspera() {
    if (!_esperando || _cuenta != null) return;
    setState(() => _digitos = '');
    _cuenta = Timer.periodic(const Duration(seconds: 1), (reloj) {
      if (!mounted || !_esperando) {
        reloj.cancel();
        _cuenta = null;
      }
      if (mounted) setState(() {});
    });
  }

  void _anadir(String digito) {
    if (_verificando || _esperando || _digitos.length >= ClaveBoveda.longitud) {
      return;
    }
    setState(() {
      _digitos += digito;
      _noCoinciden = false;
    });
    // The last digit goes in on its own: one key less every time.
    if (_digitos.length == ClaveBoveda.longitud) unawaited(_enviar());
  }

  void _borrar() {
    if (_verificando || _digitos.isEmpty) return;
    setState(() => _digitos = _digitos.substring(0, _digitos.length - 1));
  }

  void _olvideClave() {
    final recuperacion = widget.recuperacion;
    if (recuperacion == null) return;
    unawaited(
      mostrarDialogoRecuperacion(
        context,
        recuperacion: recuperacion,
        longitudNuevo: ClaveBoveda.longitud,
        tituloDialogo: '¿Olvidaste la contraseña?',
        tituloNuevo: 'Escribe la nueva contraseña',
        tituloRepetir: 'Repite la nueva contraseña',
        noCoincide: 'No coinciden: escribe otra vez la contraseña nueva.',
        mensajeExito: 'Contraseña cambiada',
        onFijar: (digitos) async {
          final nueva = ClaveBoveda.tryParse(digitos);
          if (nueva != null) await widget.acceso.fijarClaveSinActual(nueva);
        },
      ),
    );
  }

  Future<void> _enviar() async {
    final clave = ClaveBoveda.tryParse(_digitos);
    if (clave == null) return;
    if (!_creando) {
      await widget.acceso.entrar(clave);
      if (mounted) setState(() => _digitos = '');
      return;
    }
    final primera = _primera;
    if (primera == null) {
      setState(() {
        _primera = _digitos;
        _digitos = '';
      });
    } else if (primera == _digitos) {
      await widget.acceso.crearClave(clave);
    } else {
      setState(() {
        _primera = null;
        _digitos = '';
        _noCoinciden = true;
      });
    }
  }

  KeyEventResult _alPulsarTecla(FocusNode _, KeyEvent evento) {
    if (evento is! KeyDownEvent && evento is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final tecla = evento.logicalKey;
    final digito = digitoDeTecla(tecla);
    if (digito != null) {
      _anadir(digito);
    } else if (tecla == LogicalKeyboardKey.backspace) {
      _borrar();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  String get _titulo => !_creando
      ? 'Escribe la contraseña de 6 dígitos'
      : _primera == null
      ? 'Crea la contraseña de la bóveda (6 dígitos)'
      : 'Repite la contraseña';

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    return Focus(
      autofocus: true,
      onKeyEvent: _alPulsarTecla,
      child: ListenableBuilder(
        listenable: widget.acceso,
        builder: (context, _) {
          final estado = widget.acceso.estado;
          final falloClave =
              estado is BovedaBloqueada &&
              estado.incorrecta &&
              _digitos.isEmpty;
          final espera = widget.acceso.esperaRestante;
          final segundos =
              espera.inSeconds + (espera.inMilliseconds % 1000 > 0 ? 1 : 0);
          return ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: PanelClaveBoveda._ancho,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.lg,
              children: [
                Align(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tema.colorScheme.primary,
                      borderRadius: BorderRadius.circular(espaciado.md),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(espaciado.md),
                      child: Icon(
                        Icons.lock_outline,
                        size: espaciado.xl + espaciado.sm,
                        color: tema.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
                Text(
                  _titulo,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.titleMedium,
                ),
                IndicadorPin(
                  introducidos: _digitos.length,
                  total: ClaveBoveda.longitud,
                ),
                if (_esperando)
                  AvisoError('Demasiados intentos · espera $segundos s')
                else if (falloClave)
                  const AvisoError('Contraseña incorrecta')
                else if (_noCoinciden)
                  const AvisoError('No coinciden: empieza otra vez'),
                // Keeps focus here so the physical keyboard keeps working.
                ExcludeFocus(
                  child: TecladoPin(
                    cargando: _verificando || _esperando,
                    puedeEntrar: _digitos.length == ClaveBoveda.longitud,
                    onDigito: _anadir,
                    onBorrar: _borrar,
                    onEntrar: () => unawaited(_enviar()),
                    etiquetaEntrar: _creando ? 'Seguir' : 'Entrar',
                  ),
                ),
                Text(
                  'Es distinta del PIN de la app.',
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (!_creando && widget.recuperacion != null)
                  Align(
                    child: TextButton(
                      onPressed: _olvideClave,
                      child: const Text('¿Olvidaste la contraseña?'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
