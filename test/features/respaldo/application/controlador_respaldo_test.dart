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
  final contrasenas = <String?>[];
  final protegidos = <String, String>{};
  final copiasDeAntes = <String?>[];
  final podados = <(String, String, int)>[];
  String? predeterminada = 'C:/Documentos/Respaldos Inventario';

  @override
  bool get disponible => true;

  @override
  Future<ResultadoRespaldo> respaldar(
    String carpeta, {
    required DateTime fecha,
    String prefijo = 'inventario',
    String? contrasena,
  }) async {
    if (carpeta == 'E:') return CarpetaNoDisponible(carpeta);
    carpetas.add(carpeta);
    prefijos.add(prefijo);
    contrasenas.add(contrasena);
    return RespaldoGuardado(ruta: '$carpeta/x.inventario', bytes: 10);
  }

  @override
  Future<List<ArchivoRespaldo>> enCarpeta(String carpeta) async => const [];

  @override
  Future<bool> estaProtegido(String archivo) async =>
      protegidos.containsKey(archivo);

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
    String? contrasena,
    String? contrasenaCopia,
  }) async {
    copiasDeAntes.add(contrasenaCopia);
    final clave = protegidos[archivo];
    if (clave == null) {
      return const RestauracionPreparada(copiaDeAntes: 'antes');
    }
    if (contrasena == null) return const RespaldoPideContrasena();
    if (contrasena != clave) return const ContrasenaIncorrecta();
    return const RestauracionPreparada(copiaDeAntes: 'antes');
  }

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

  group('password protection', () {
    const clave = 'clave-segura-1';

    test('activating keeps only the print and protects new backups', () async {
      await respaldo.activarProteccion(clave);
      expect(respaldo.protegido, isTrue);
      expect(respaldo.faltaContrasena, isFalse);
      final guardado = (await almacen.leer()).huellaContrasena;
      expect(guardado, isNot(contains(clave)));
      await respaldo.respaldar(carpeta: 'D:/Mano');
      expect(gestor.contrasenas.last, clave);
    });

    test('without protection nothing is encrypted', () async {
      await respaldo.respaldar(carpeta: 'D:/Mano');
      expect(gestor.contrasenas, [null]);
    });

    test('after a restart a manual backup asks for the password', () async {
      await respaldo.activarProteccion(clave);
      final huella = (await almacen.leer()).huellaContrasena;
      await abrir(AjustesRespaldo(automatico: false, huellaContrasena: huella));
      expect(respaldo.faltaContrasena, isTrue);
      final resultado = await respaldo.respaldar(carpeta: 'D:/Mano');
      expect(resultado, isA<RespaldoPideContrasena>());
      expect(gestor.contrasenas, isEmpty);
    });

    test('after a restart the automatic one waits for the password', () async {
      await respaldo.activarProteccion(clave);
      final huella = (await almacen.leer()).huellaContrasena;
      await abrir(AjustesRespaldo(huellaContrasena: huella));
      expect(await respaldo.respaldarSiToca(), isNull);
      expect(gestor.carpetas, isEmpty);
      expect(respaldo.hayQuePedirContrasena, isTrue);
      expect(await respaldo.introducirContrasena('otra-cosa-1'), isFalse);
      expect(respaldo.faltaContrasena, isTrue);
      expect(await respaldo.introducirContrasena(clave), isTrue);
      expect(respaldo.hayQuePedirContrasena, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(gestor.contrasenas, [clave]);
    });

    test('removing protection forgets the password and the print', () async {
      await respaldo.activarProteccion(clave);
      await respaldo.quitarProteccion();
      expect(respaldo.protegido, isFalse);
      expect((await almacen.leer()).huellaContrasena, isNull);
      await respaldo.respaldar(carpeta: 'D:/Mano');
      expect(gestor.contrasenas.last, isNull);
    });

    test('restoring a protected file needs its own password', () async {
      gestor.protegidos['a.inventario'] = 'la-del-archivo';
      expect(await respaldo.estaProtegido('a.inventario'), isTrue);
      expect(
        await respaldo.prepararRestauracion('a.inventario'),
        isA<RespaldoPideContrasena>(),
      );
      expect(
        await respaldo.prepararRestauracion('a.inventario', contrasena: 'no'),
        isA<ContrasenaIncorrecta>(),
      );
      expect(
        await respaldo.prepararRestauracion(
          'a.inventario',
          contrasena: 'la-del-archivo',
        ),
        isA<RestauracionPreparada>(),
      );
    });

    test('the copy made before restoring uses the backups password', () async {
      await respaldo.activarProteccion(clave);
      await respaldo.prepararRestauracion('b.inventario');
      expect(gestor.copiasDeAntes, [clave]);
    });
  });
}
