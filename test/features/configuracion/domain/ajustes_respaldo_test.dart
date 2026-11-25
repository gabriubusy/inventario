import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/configuracion/domain/ajustes_respaldo.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/respaldo/domain/archivo_respaldo.dart';

void main() {
  final hoy = DateTime(2026, 10, 29, 15, 12);

  test('reminds when there was never a backup', () {
    expect(const AjustesRespaldo().hayQueRecordar(hoy), isTrue);
  });

  test('reminds once the chosen days have passed', () {
    final ajustes = AjustesRespaldo(ultimo: DateTime(2026, 10, 22, 20));
    expect(ajustes.diasSinRespaldo(hoy), 7);
    expect(ajustes.hayQueRecordar(hoy), isTrue);
    expect(ajustes.copyWith(diasRecordatorio: 8).hayQueRecordar(hoy), isFalse);
  });

  test('"Mañana" hides it for the rest of today only', () {
    final pospuesto = AjustesRespaldo(pospuestoHasta: DateTime(2026, 10, 29));
    expect(pospuesto.hayQueRecordar(hoy), isFalse);
    expect(pospuesto.hayQueRecordar(DateTime(2026, 10, 30, 8)), isTrue);
  });

  test('automatic backups are on by default and due after the days', () {
    const ajustes = AjustesRespaldo();
    expect(ajustes.automatico, isTrue);
    expect(ajustes.hayQueRespaldar(hoy), isTrue);
    final reciente = AjustesRespaldo(
      ultimo: hoy.subtract(const Duration(days: 3)),
    );
    expect(reciente.hayQueRespaldar(hoy), isFalse);
    expect(reciente.copyWith(diasRecordatorio: 3).hayQueRespaldar(hoy), isTrue);
    expect(ajustes.copyWith(automatico: false).automatico, isFalse);
    final conExtra = ajustes.copyWith(carpetaExtra: 'G:/Nube');
    expect(conExtra.carpetaExtra, 'G:/Nube');
    expect(conExtra.copyWith(sinCarpetaExtra: true).carpetaExtra, isNull);
  });

  test('backup names sort by date and sizes read short', () {
    expect(nombreRespaldo(hoy), 'inventario 2026-10-29 151200.inventario');
    expect(
      nombreRespaldo(hoy, copia: 2),
      'inventario 2026-10-29 151200 (2).inventario',
    );
    expect(textoTamano(820 * 1024), '820 KB');
    expect(textoTamano(4404019), '4,2 MB');
  });

  test('the header leaves out what is empty', () {
    const datos = DatosNegocio(nombre: 'La Esquina', telefono: '0414-1234567');
    expect(datos.encabezado, 'La Esquina · 0414-1234567');
    expect(const DatosNegocio().vacio, isTrue);
  });

  test('protection is on while there is a print, and can be removed', () {
    const protegido = AjustesRespaldo(huellaContrasena: 'huella');
    expect(const AjustesRespaldo().protegido, isFalse);
    expect(protegido.protegido, isTrue);
    expect(protegido.copyWith(automatico: false).protegido, isTrue);
    expect(protegido.copyWith(sinContrasena: true).protegido, isFalse);
  });
}
