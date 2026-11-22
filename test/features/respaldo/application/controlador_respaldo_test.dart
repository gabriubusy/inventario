import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/configuracion/data/almacen_ajustes_respaldo_en_memoria.dart';
import 'package:inventario/features/configuracion/domain/ajustes_respaldo.dart';
import 'package:inventario/features/respaldo/application/controlador_respaldo.dart';
import 'package:inventario/features/respaldo/domain/archivo_respaldo.dart';
import 'package:inventario/features/respaldo/domain/gestor_respaldos.dart';
import 'package:inventario/features/respaldo/domain/resultado_respaldo.dart';

class _GestorFalso implements GestorRespaldos {
  final copias = <String>[];
  final carpetas = <String>[];
  final prefijos = <String>[];
  final podados = <(String, String, int)>[];
  String? predeterminada = 'C:/Documentos/Respaldos Inventario';

  @override
  bool get disponible => true;

  @override
  Future<ResultadoRespaldo> respaldar(
    String carpeta, {
    required DateTime fecha,
    String prefijo = 'inventario',
  }) async {
    if (carpeta == 'E:') return CarpetaNoDisponible(carpeta);
    carpetas.add(carpeta);
    prefijos.add(prefijo);
    return RespaldoGuardado(ruta: '$carpeta/x.inventario', bytes: 10);
  }

  @override
  Future<List<ArchivoRespaldo>> enCarpeta(String carpeta) async => const [];

  @override
  Future<bool> copiarA(String ruta, String carpeta) async {
    if (carpeta == 'E:') return false;
    copias.add(carpeta);
    return true;
  }

  @override
  Future<String?> carpetaPredeterminada() async => predeterminada;

  @override
  Future<void> quitarSobrantes(
    String carpeta, {
    required String prefijo,
    required int conservar,
  }) async => podados.add((carpeta, prefijo, conservar));

  @override
  Future<ResultadoRespaldo> prepararRestauracion(
    String archivo, {
    required DateTime fecha,
  }) async => const RestauracionPreparada(copiaDeAntes: 'antes');

  @override
  void cerrarApp() {}
}

void main() {
  var ahora = DateTime(2026, 10, 29, 15, 12);
  late _GestorFalso gestor;
  late AlmacenAjustesRespaldoEnMemoria almacen;
  late ControladorRespaldo respaldo;

  Future<void> abrir([
    AjustesRespaldo ajustes = const AjustesRespaldo(),
  ]) async {
    almacen = AlmacenAjustesRespaldoEnMemoria(ajustes);
    respaldo = ControladorRespaldo(gestor, almacen, ahora: () => ahora);
    await respaldo.cargar();
  }

  setUp(() async {
    ahora = DateTime(2026, 10, 29, 15, 12);
    gestor = _GestorFalso();
    await abrir(const AjustesRespaldo(automatico: false));
  });

  tearDown(() => respaldo.dispose());

  test('a backup remembers its folder and when it was made', () async {
    expect(respaldo.hayQueRecordar, isTrue);
    await respaldo.respaldar(carpeta: 'D:/Respaldos');
    expect(respaldo.ajustes.carpeta, 'D:/Respaldos');
    expect(respaldo.ajustes.ultimo, ahora);
    expect(respaldo.hayQueRecordar, isFalse);
    expect((await almacen.leer()).carpeta, 'D:/Respaldos');
  });

  test('the next one goes to the saved folder', () async {
    await respaldo.cambiarCarpeta('D:/Respaldos');
    await respaldo.respaldar();
    expect(gestor.carpetas, ['D:/Respaldos']);
  });

  test('a missing folder changes nothing', () async {
    final resultado = await respaldo.respaldar(carpeta: 'E:');
    expect(resultado, isA<CarpetaNoDisponible>());
    expect(respaldo.ajustes, const AjustesRespaldo(automatico: false));
  });

  test('"Mañana" hides the reminder today', () async {
    await respaldo.posponer();
    expect(respaldo.hayQueRecordar, isFalse);
  });

  group('automatic backups', () {
    test('the first start backs up into the default folder', () async {
      await abrir();
      final resultado = await respaldo.respaldarSiToca();
      expect(resultado, isA<RespaldoGuardado>());
      expect(gestor.carpetas, ['C:/Documentos/Respaldos Inventario']);
      expect(gestor.prefijos, [ControladorRespaldo.prefijoAutomatico]);
      expect(respaldo.ajustes.ultimo, ahora);
      expect(respaldo.ajustes.carpeta, 'C:/Documentos/Respaldos Inventario');
    });

    test('the chosen folder is used when there is one', () async {
      await abrir(const AjustesRespaldo(carpeta: 'D:/Pendrive'));
      await respaldo.respaldarSiToca();
      expect(gestor.carpetas, ['D:/Pendrive']);
    });

    test('nothing is made before the days are up', () async {
      await abrir(
        AjustesRespaldo(ultimo: ahora.subtract(const Duration(days: 2))),
      );
      expect(await respaldo.respaldarSiToca(), isNull);
      expect(gestor.carpetas, isEmpty);
      ahora = ahora.add(const Duration(days: 5));
      expect(await respaldo.respaldarSiToca(), isA<RespaldoGuardado>());
    });

    test('nothing is made when switched off', () async {
      await respaldo.cambiarAutomatico(activado: false);
      expect(await respaldo.respaldarSiToca(), isNull);
    });

    test('an unplugged stick falls back to the default folder', () async {
      await abrir(const AjustesRespaldo(carpeta: 'E:'));
      final resultado = await respaldo.respaldarSiToca();
      expect(resultado, isA<RespaldoGuardado>());
      expect(gestor.carpetas, ['C:/Documentos/Respaldos Inventario']);
      // The folder the user picked is not replaced.
      expect(respaldo.ajustes.carpeta, 'E:');
      expect(respaldo.hayQueRecordar, isFalse);
    });

    test('with no folder that works the reminder comes back', () async {
      gestor.predeterminada = null;
      await abrir(const AjustesRespaldo(carpeta: 'E:'));
      final resultado = await respaldo.respaldarSiToca();
      expect(resultado, isA<CarpetaNoDisponible>());
      expect(respaldo.hayQueRecordar, isTrue);
    });

    test('only the newest ten automatic copies are kept', () async {
      await abrir();
      await respaldo.respaldarSiToca();
      expect(gestor.podados, [
        (
          'C:/Documentos/Respaldos Inventario',
          ControladorRespaldo.prefijoAutomatico,
          10,
        ),
      ]);
    });

    test('the reminder stays quiet while automatic ones are on', () async {
      await abrir();
      expect(respaldo.hayQueRecordar, isFalse);
    });

    test('every backup is also copied to the extra folder', () async {
      await abrir(const AjustesRespaldo(carpetaExtra: 'G:/Nube'));
      await respaldo.respaldarSiToca();
      expect(gestor.copias, ['G:/Nube']);
      expect(respaldo.falloCopiaExtra, isFalse);
      await respaldo.respaldar(carpeta: 'D:/Mano');
      expect(gestor.copias, ['G:/Nube', 'G:/Nube']);
    });

    test('an extra folder that fails does not spoil the backup', () async {
      await abrir(const AjustesRespaldo(carpetaExtra: 'E:'));
      final resultado = await respaldo.respaldarSiToca();
      expect(resultado, isA<RespaldoGuardado>());
      expect(respaldo.falloCopiaExtra, isTrue);
      expect(respaldo.hayQueRecordar, isFalse);
      await respaldo.quitarCarpetaExtra();
      expect(respaldo.ajustes.carpetaExtra, isNull);
      expect(respaldo.falloCopiaExtra, isFalse);
    });

    test('turning it on makes the one that is due', () async {
      await respaldo.cambiarAutomatico(activado: true);
      await Future<void>.delayed(Duration.zero);
      expect(gestor.carpetas, ['C:/Documentos/Respaldos Inventario']);
    });
  });
}
