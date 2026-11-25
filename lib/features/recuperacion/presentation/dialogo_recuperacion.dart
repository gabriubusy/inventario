import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/encabezado_dialogo.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/features/autenticacion/presentation/aviso_error.dart';
import 'package:inventario/features/autenticacion/presentation/indicador_pin.dart';
import 'package:inventario/features/autenticacion/presentation/teclado_pin.dart';
import 'package:inventario/features/autenticacion/presentation/teclas_pin.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/recuperacion/domain/generador_codigo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_pedir_codigo.dart';
import 'package:inventario/features/recuperacion/domain/resultado_verificar_codigo.dart';

/// Opens the shared "code, then new value" flow: a 6-digit email code,
/// then the new PIN or vault password typed twice. [longitudNuevo] is how
/// many digits the new value takes; the rest of the strings are spelled
/// out by the caller so "PIN" and "contraseña" each get their own gender.
Future<void> mostrarDialogoRecuperacion(
  BuildContext context, {
  required ControladorRecuperacion recuperacion,
  required int longitudNuevo,
  required String tituloDialogo,
  required String tituloNuevo,
  required String tituloRepetir,
  required String noCoincide,
  required String mensajeExito,
  required Future<void> Function(String digitos) onFijar,
}) => showDialog<void>(
  context: context,
  builder: (_) => DialogoRecuperacion(
    recuperacion: recuperacion,
    longitudNuevo: longitudNuevo,
    tituloDialogo: tituloDialogo,
    tituloNuevo: tituloNuevo,
    tituloRepetir: tituloRepetir,
    noCoincide: noCoincide,
    mensajeExito: mensajeExito,
    onFijar: onFijar,
  ),
);

enum _Paso { codigo, nuevo, repetir }

class DialogoRecuperacion extends StatefulWidget {
  const DialogoRecuperacion({
    super.key,
    required this.recuperacion,
    required this.longitudNuevo,
    required this.tituloDialogo,
    required this.tituloNuevo,
    required this.tituloRepetir,
    required this.noCoincide,
    required this.mensajeExito,
    required this.onFijar,
  });

  static const _ancho = 400.0;

  final ControladorRecuperacion recuperacion;
  final int longitudNuevo;
  final String tituloDialogo;
  final String tituloNuevo;
  final String tituloRepetir;
  final String noCoincide;
  final String mensajeExito;
  final Future<void> Function(String digitos) onFijar;

  @override
  State<DialogoRecuperacion> createState() => _DialogoRecuperacionState();
}

class _DialogoRecuperacionState extends State<DialogoRecuperacion> {
  var _paso = _Paso.codigo;
  var _digitos = '';
  String? _nuevo;
  String? _error;
  var _ocupado = false;
  var _pidiendo = true;
  ResultadoPedirCodigo? _resultadoPedido;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    unawaited(_pedir());
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _pedir() async {
    setState(() {
      _pidiendo = true;
      _error = null;
    });
    final resultado = await widget.recuperacion.pedirCodigo();
    if (!mounted) return;
    setState(() {
      _pidiendo = false;
      _resultadoPedido = resultado;
      _digitos = '';
    });
  }

  void _anadir(String digito) {
    final total = _paso == _Paso.codigo
        ? GeneradorCodigo.longitud
        : widget.longitudNuevo;
    if (_ocupado || _digitos.length >= total) return;
    setState(() {
      _digitos += digito;
      _error = null;
    });
    if (_digitos.length == total && _paso != _Paso.repetir) _siguiente();
  }

  void _borrar() {
    if (_ocupado || _digitos.isEmpty) return;
    setState(() => _digitos = _digitos.substring(0, _digitos.length - 1));
  }

  void _siguiente() {
    switch (_paso) {
      case _Paso.codigo:
        _verificar();
      case _Paso.nuevo:
        setState(() {
          _nuevo = _digitos;
          _paso = _Paso.repetir;
          _digitos = '';
        });
      case _Paso.repetir:
        if (_digitos != _nuevo) {
          setState(() {
            _nuevo = null;
            _digitos = '';
            _paso = _Paso.nuevo;
            _error = widget.noCoincide;
          });
          return;
        }
        unawaited(_fijar());
    }
  }

  void _verificar() {
    final resultado = widget.recuperacion.verificarCodigo(_digitos);
    switch (resultado) {
      case CodigoCorrecto():
        setState(() {
          _paso = _Paso.nuevo;
          _digitos = '';
        });
      case CodigoIncorrecto():
        setState(() {
          _digitos = '';
          _error = 'Código incorrecto.';
        });
      case CodigoExpirado():
        setState(() {
          _digitos = '';
          _error = 'El código expiró. Pide uno nuevo.';
        });
      case SinCodigoPedido():
        setState(() {
          _digitos = '';
          _error = 'Pide un código primero.';
        });
      case DemasiadosIntentos(:final esperaHasta):
        setState(() {
          _digitos = '';
          _error = esperaHasta == null
              ? 'Demasiados intentos. Pide un código nuevo.'
              : null;
        });
    }
  }

  Future<void> _fijar() async {
    final nuevo = _nuevo;
    if (nuevo == null) return;
    setState(() => _ocupado = true);
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    await widget.onFijar(nuevo);
    if (!mounted) return;
    navegador.pop();
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(widget.mensajeExito)));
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
    } else if (tecla == LogicalKeyboardKey.enter ||
        tecla == LogicalKeyboardKey.numpadEnter) {
      _siguiente();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  String get _titulo => switch (_paso) {
    _Paso.codigo => 'Escribe el código que llegó por correo',
    _Paso.nuevo => widget.tituloNuevo,
    _Paso.repetir => widget.tituloRepetir,
  };

  Widget _contenido(BuildContext context) {
    final tema = Theme.of(context);
    final espaciado = context.espaciado;
    if (_pidiendo) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final resultado = _resultadoPedido;
    switch (resultado) {
      case SinCorreoConfigurado():
        return const _Explicacion(
          'No hay un correo de recuperación configurado. Alguien con '
          'sesión abierta debe escribirlo en Configuración (Ctrl+,) · '
          'Recuperación por correo antes de poder usar esto.',
        );
      case EnvioNoConfigurado():
        return _Explicacion(
          'El envío de correo no está configurado en este equipo.',
          onReintentar: _pedir,
        );
      case EnvioFallido():
        return _Explicacion(
          'No se pudo enviar el correo. Revisa la conexión e intenta otra vez.',
          onReintentar: _pedir,
        );
      case EsperaParaReenviar() || CodigoEnviado() || null:
        break;
    }
    final estaEnCodigo = _paso == _Paso.codigo;
    final total = estaEnCodigo
        ? GeneradorCodigo.longitud
        : widget.longitudNuevo;
    final esperaBloqueo = widget.recuperacion.esperaRestante;
    final bloqueado = esperaBloqueo > Duration.zero;
    final espera = widget.recuperacion.esperaParaReenviar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: espaciado.lg,
      children: [
        Text(
          _titulo,
          textAlign: TextAlign.center,
          style: tema.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        IndicadorPin(introducidos: _digitos.length, total: total),
        if (bloqueado)
          AvisoError(
            'Demasiados intentos · espera ${esperaBloqueo.inSeconds + 1} s',
          )
        else if (_error != null)
          AvisoError(_error!),
        ExcludeFocus(
          child: TecladoPin(
            cargando: _ocupado || bloqueado,
            puedeEntrar: _digitos.length == total,
            onDigito: _anadir,
            onBorrar: _borrar,
            onEntrar: _siguiente,
            etiquetaEntrar: _paso == _Paso.repetir ? 'Guardar' : 'Siguiente',
          ),
        ),
        if (estaEnCodigo)
          Align(
            child: TextButton(
              onPressed: espera > Duration.zero
                  ? null
                  : () => unawaited(_pedir()),
              child: Text(
                espera > Duration.zero
                    ? 'Reenviar código (${espera.inSeconds + 1} s)'
                    : 'Reenviar código',
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: DialogoRecuperacion._ancho),
        child: Focus(
          autofocus: true,
          onKeyEvent: _alPulsarTecla,
          child: Padding(
            padding: EdgeInsets.all(espaciado.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: espaciado.lg,
              children: [
                EncabezadoDialogo(
                  titulo: widget.tituloDialogo,
                  icono: Icons.mail_outline,
                ),
                _contenido(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Explicacion extends StatelessWidget {
  const _Explicacion(this.mensaje, {this.onReintentar});

  final String mensaje;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    final espaciado = context.espaciado;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: espaciado.lg,
      children: [
        AvisoError(mensaje),
        if (onReintentar case final reintentar?)
          Align(
            child: TextButton(
              onPressed: reintentar,
              child: const Text('Reintentar'),
            ),
          ),
      ],
    );
  }
}
