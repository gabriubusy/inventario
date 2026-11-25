import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario/app/atajos_de_teclado.dart';
import 'package:inventario/app/espaciado.dart';
import 'package:inventario/app/tecla_atajo.dart';
import 'package:inventario/features/autenticacion/application/controlador_bloqueo.dart';
import 'package:inventario/features/autenticacion/presentation/seccion_bloqueo.dart';
import 'package:inventario/features/configuracion/application/controlador_negocio.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/configuracion/presentation/bloque_configuracion.dart';
import 'package:inventario/features/configuracion/presentation/campos_negocio.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recibos/presentation/seccion_recibo.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/recuperacion/presentation/seccion_correo_recuperacion.dart';
import 'package:inventario/features/respaldo/application/controlador_respaldo.dart';
import 'package:inventario/features/respaldo/presentation/acciones_respaldo.dart';
import 'package:inventario/features/respaldo/presentation/seccion_respaldo.dart';

/// Ctrl+, from home (option A of "Fase 5 Inventario"): one page with the
/// shop's details, backups and the PIN. Ctrl+S saves, Ctrl+B backs up.
class PantallaConfiguracion extends StatefulWidget {
  const PantallaConfiguracion({
    super.key,
    required this.negocio,
    required this.respaldo,
    required this.onCambiarPin,
    this.bloqueo,
    this.recibos,
    this.recuperacion,
    this.elegirCarpeta = elegirCarpetaDelEquipo,
    this.elegirArchivo = elegirRespaldoDelEquipo,
  });

  static const _anchoMaximo = 900.0;

  final ControladorNegocio negocio;
  final ControladorRespaldo respaldo;
  final VoidCallback onCambiarPin;

  /// Locking on its own after a while idle; optional in tests.
  final ControladorBloqueo? bloqueo;

  /// Paper of the sale receipt; optional in tests.
  final ControladorRecibos? recibos;

  /// Recovering a forgotten PIN or vault password by email; optional in
  /// tests.
  final ControladorRecuperacion? recuperacion;
  final ElegirCarpeta elegirCarpeta;
  final ElegirArchivoRespaldo elegirArchivo;

  @override
  State<PantallaConfiguracion> createState() => _PantallaConfiguracionState();
}

class _PantallaConfiguracionState extends State<PantallaConfiguracion> {
  late final _nombre = TextEditingController(text: widget.negocio.datos.nombre);
  late final _rif = TextEditingController(text: widget.negocio.datos.rif);
  late final _direccion = TextEditingController(
    text: widget.negocio.datos.direccion,
  );
  late final _telefono = TextEditingController(
    text: widget.negocio.datos.telefono,
  );
  late final _correoRecuperacion = TextEditingController(
    text: widget.negocio.datos.correoRecuperacion,
  );

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _rif,
      _direccion,
      _telefono,
      _correoRecuperacion,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Ctrl+S twice in a row must not save twice.
  var _guardando = false;

  DatosNegocio get _escritos => DatosNegocio(
    nombre: _nombre.text.trim(),
    rif: _rif.text.trim(),
    direccion: _direccion.text.trim(),
    telefono: _telefono.text.trim(),
    correoRecuperacion: _correoRecuperacion.text.trim(),
  );

  /// Leaving keeps what was typed: it saves on the way out, no question.
  Future<void> _salir() async {
    final navegador = Navigator.of(context);
    if (_escritos != widget.negocio.datos) await _guardar();
    navegador.pop();
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    _guardando = true;
    final mensajero = ScaffoldMessenger.of(context);
    await widget.negocio.guardar(_escritos);
    _guardando = false;
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Datos del negocio guardados')),
      );
  }

  Map<ShortcutActivator, VoidCallback> get _atajos => {
    const SingleActivator(LogicalKeyboardKey.escape): () =>
        unawaited(Navigator.of(context).maybePop()),
    const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
        unawaited(_guardar()),
    const SingleActivator(LogicalKeyboardKey.keyB, control: true): () =>
        unawaited(
          respaldarAhora(
            context,
            widget.respaldo,
            elegir: widget.elegirCarpeta,
          ),
        ),
    const SingleActivator(LogicalKeyboardKey.keyL, control: true, shift: true):
        widget.onCambiarPin,
  };

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    final espaciado = context.espaciado;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_salir());
      },
      child: AtajosDeTeclado(
        atajos: _atajos,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Configuración'),
            actions: [
              Padding(
                padding: EdgeInsets.only(right: espaciado.xl),
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => unawaited(_guardar()),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: espaciado.sm,
                    children: [
                      const Text('Guardar'),
                      TeclaAtajo('Ctrl+S', color: colores.onPrimary),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(espaciado.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PantallaConfiguracion._anchoMaximo,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: espaciado.lg,
                  children: [
                    BloqueConfiguracion(
                      titulo: 'Datos del negocio',
                      detalle: 'Salen en los PDF de reportes',
                      child: CamposNegocio(
                        nombre: _nombre,
                        rif: _rif,
                        direccion: _direccion,
                        telefono: _telefono,
                        onGuardar: () => unawaited(_guardar()),
                      ),
                    ),
                    BloqueConfiguracion(
                      titulo: 'Respaldo',
                      child: SeccionRespaldo(
                        respaldo: widget.respaldo,
                        elegirCarpeta: widget.elegirCarpeta,
                        elegirArchivo: widget.elegirArchivo,
                      ),
                    ),
                    if (widget.recibos case final recibos?)
                      BloqueConfiguracion(
                        titulo: 'Recibo de venta',
                        child: SeccionRecibo(recibos: recibos),
                      ),
                    if (widget.recuperacion case final recuperacion?)
                      BloqueConfiguracion(
                        titulo: 'Recuperación por correo',
                        child: SeccionCorreoRecuperacion(
                          correo: _correoRecuperacion,
                          recuperacion: recuperacion,
                          onGuardar: () => unawaited(_guardar()),
                        ),
                      ),
                    BloqueConfiguracion(
                      titulo: 'PIN de acceso',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: espaciado.lg,
                        children: [
                          OutlinedButton(
                            onPressed: widget.onCambiarPin,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: espaciado.sm,
                              children: [
                                const Text('Cambiar PIN'),
                                TeclaAtajo(
                                  'Ctrl+Shift+L',
                                  color: colores.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                          if (widget.bloqueo case final bloqueo?)
                            SeccionBloqueo(bloqueo: bloqueo),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
