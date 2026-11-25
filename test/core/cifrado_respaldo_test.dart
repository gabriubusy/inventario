import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/cifrado_respaldo.dart';

void main() {
  final datos = Uint8List.fromList(utf8.encode('todo el inventario ' * 50));
  Uint8List cifrar(String clave) =>
      CifradoRespaldo.cifrarAhora(datos, clave, rondasClave: 10);

  test('un respaldo cifrado se abre con la misma contraseña', () {
    final cifrado = cifrar('clave-larga-1');
    expect(CifradoRespaldo.descifrarAhora(cifrado, 'clave-larga-1'), datos);
  });

  test('con otra contraseña no se abre', () {
    expect(
      CifradoRespaldo.descifrarAhora(cifrar('clave-larga-1'), 'otra'),
      isNull,
    );
  });

  test('un byte cambiado en el contenido se detecta', () {
    final cifrado = cifrar('clave-larga-1');
    cifrado[cifrado.length - 20] ^= 1;
    expect(CifradoRespaldo.descifrarAhora(cifrado, 'clave-larga-1'), isNull);
  });

  test('un byte cambiado en la cabecera se detecta', () {
    final cifrado = cifrar('clave-larga-1');
    cifrado[30] ^= 1;
    expect(CifradoRespaldo.descifrarAhora(cifrado, 'clave-larga-1'), isNull);
  });

  test('cada archivo lleva su sal y su nonce', () {
    expect(cifrar('clave-larga-1'), isNot(cifrar('clave-larga-1')));
  });

  test('el contenido no se ve en claro', () {
    expect(
      utf8.decode(cifrar('x'), allowMalformed: true),
      isNot(contains('inventario')),
    );
  });

  test('esCifrado distingue un zip normal de uno cifrado', () {
    expect(CifradoRespaldo.esCifrado(cifrar('x')), isTrue);
    expect(CifradoRespaldo.esCifrado([0x50, 0x4b, 3, 4, ...datos]), isFalse);
    expect(CifradoRespaldo.esCifrado(const []), isFalse);
  });

  test('un archivo truncado no se abre ni falla', () {
    final cifrado = cifrar('x');
    expect(CifradoRespaldo.descifrarAhora(cifrado.sublist(0, 20), 'x'), isNull);
  });

  test('la versión asíncrona hace la ida y vuelta', () async {
    final cifrado = await CifradoRespaldo.cifrar(datos, 'clave-larga-1');
    expect(await CifradoRespaldo.descifrar(cifrado, 'clave-larga-1'), datos);
  });
}
