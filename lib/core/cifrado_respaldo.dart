import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:inventario/core/huella_clave.dart';
import 'package:pointycastle/export.dart';

/// Password protection for a backup file: AES-256-GCM with a key made from
/// the password by PBKDF2-SHA256 and a fresh salt per file. Layout:
/// magic (8) | rounds (4) | salt (16) | nonce (12) | ciphertext + tag (16).
/// The header is authenticated too, so any change to the file is detected.
abstract final class CifradoRespaldo {
  static final _magia = Uint8List.fromList(utf8.encode('INVCIF01'));
  static const _bytesRondas = 4;
  static const _bytesSal = 16;
  static const _bytesNonce = 12;
  static const _bytesEtiqueta = 16;
  static const _cabecera = 8 + _bytesRondas + _bytesSal + _bytesNonce;

  /// A little more than the PIN print: a backup can be attacked offline.
  static const rondas = 200000;

  /// True when [bytes] start like a protected backup; a plain zip never does.
  static bool esCifrado(List<int> bytes) =>
      bytes.length >= _cabecera + _bytesEtiqueta && empiezaComoCifrado(bytes);

  /// Only the magic is checked: enough when just the start was read.
  static bool empiezaComoCifrado(List<int> bytes) {
    if (bytes.length < _magia.length) return false;
    for (var i = 0; i < _magia.length; i++) {
      if (bytes[i] != _magia[i]) return false;
    }
    return true;
  }

  /// How many bytes [esCifrado] needs to look at.
  static int get bytesDeMagia => _magia.length;

  /// Off the UI isolate: the key derivation alone takes a good while.
  static Future<Uint8List> cifrar(Uint8List datos, String contrasena) =>
      _fuera(() => cifrarAhora(datos, contrasena));

  /// Null when the password is wrong or the file was changed or damaged;
  /// GCM cannot tell those apart, and the user gets the same advice.
  static Future<Uint8List?> descifrar(Uint8List datos, String contrasena) =>
      _fuera(() => descifrarAhora(datos, contrasena));

  static Future<T> _fuera<T>(T Function() trabajo) =>
      kIsWeb ? Future.value(trabajo()) : Isolate.run(trabajo);

  /// [rondasClave] only for tests.
  static Uint8List cifrarAhora(
    Uint8List datos,
    String contrasena, {
    int rondasClave = rondas,
    Random? azar,
  }) {
    final generador = azar ?? Random.secure();
    Uint8List aleatorio(int n) =>
        Uint8List.fromList(List.generate(n, (_) => generador.nextInt(256)));
    final sal = aleatorio(_bytesSal);
    final nonce = aleatorio(_bytesNonce);
    final cabecera = BytesBuilder()
      ..add(_magia)
      ..add((ByteData(4)..setUint32(0, rondasClave)).buffer.asUint8List())
      ..add(sal)
      ..add(nonce);
    final cifrado = _gcm(
      cifrar: true,
      clave: _clave(contrasena, sal, rondasClave),
      nonce: nonce,
      cabecera: cabecera.toBytes(),
    ).process(datos);
    return (cabecera..add(cifrado)).toBytes();
  }

  static Uint8List? descifrarAhora(Uint8List datos, String contrasena) {
    if (!esCifrado(datos)) return null;
    final vista = ByteData.sublistView(datos);
    final rondasClave = vista.getUint32(_magia.length);
    if (rondasClave < 1) return null;
    final inicioSal = _magia.length + _bytesRondas;
    final sal = datos.sublist(inicioSal, inicioSal + _bytesSal);
    final nonce = datos.sublist(inicioSal + _bytesSal, _cabecera);
    try {
      return _gcm(
        cifrar: false,
        clave: _clave(contrasena, sal, rondasClave),
        nonce: nonce,
        cabecera: datos.sublist(0, _cabecera),
      ).process(datos.sublist(_cabecera));
      // A wrong key or a changed byte fails the tag check.
    } on InvalidCipherTextException {
      return null;
    }
  }

  static Uint8List _clave(String contrasena, List<int> sal, int rondas) =>
      Uint8List.fromList(
        HuellaClave.pbkdf2(utf8.encode(contrasena), sal, rondas),
      );

  static GCMBlockCipher _gcm({
    required bool cifrar,
    required Uint8List clave,
    required Uint8List nonce,
    required Uint8List cabecera,
  }) => GCMBlockCipher(AESEngine())
    ..init(
      cifrar,
      AEADParameters(KeyParameter(clave), _bytesEtiqueta * 8, nonce, cabecera),
    );
}
