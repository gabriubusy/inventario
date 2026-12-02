// Renders the shop's shield into every icon the app uses.
// Run from the project root: dart run tool/generar_iconos.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart';

const _logo = 'assets/logo/logo_cheches.png';

late final Image _escudo;

/// The shield scaled to [alto] pixels tall, never above its native size.
Image _escudoDe(int alto) => copyResize(
  _escudo,
  height: math.min(alto, _escudo.height),
  interpolation: Interpolation.cubic,
);

Image _centrar(Image lienzo, Image escudo) => compositeImage(
  lienzo,
  escudo,
  dstX: (lienzo.width - escudo.width) ~/ 2,
  dstY: (lienzo.height - escudo.height) ~/ 2,
);

/// Square canvas with the shield centred and [margen] around it; transparent
/// unless [blanco].
Image _cuadrado(int lado, {double margen = 0.06, bool blanco = false}) {
  final lienzo = Image(width: lado, height: lado, numChannels: 4);
  if (blanco) fill(lienzo, color: ColorRgba8(255, 255, 255, 255));
  return _centrar(lienzo, _escudoDe((lado * (1 - 2 * margen)).round()));
}

/// White 24-bit canvas, as the Inno Setup wizard wants its bitmaps.
Image _panel(int ancho, int alto, double ocupa) {
  final lienzo = Image(width: ancho, height: alto, numChannels: 3);
  fill(lienzo, color: ColorRgb8(255, 255, 255));
  final porAncho = (ancho * ocupa * _escudo.height / _escudo.width).round();
  final h = math.min(porAncho, (alto * ocupa).round());
  return _centrar(lienzo, _escudoDe(h));
}

/// ICO with PNG layers embedded.
Uint8List _ico(List<int> lados) {
  final capas = [for (final l in lados) encodePng(_cuadrado(l))];
  final cabecera = ByteData(6 + 16 * capas.length)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, capas.length, Endian.little);
  var desplazamiento = cabecera.lengthInBytes;
  for (var i = 0; i < capas.length; i++) {
    final base = 6 + 16 * i;
    final lado = lados[i] >= 256 ? 0 : lados[i];
    cabecera
      ..setUint8(base, lado)
      ..setUint8(base + 1, lado)
      ..setUint16(base + 4, 1, Endian.little)
      ..setUint16(base + 6, 32, Endian.little)
      ..setUint32(base + 8, capas[i].length, Endian.little)
      ..setUint32(base + 12, desplazamiento, Endian.little);
    desplazamiento += capas[i].length;
  }
  return Uint8List.fromList([
    ...cabecera.buffer.asUint8List(),
    for (final c in capas) ...c,
  ]);
}

/// A classic 24-bit BI_RGB bitmap (40-byte BITMAPINFOHEADER, no colour
/// masks): the `image` package's own `encodeBmp` writes a 124-byte
/// BITMAPV5HEADER with BI_BITFIELDS, which Inno Setup's wizard loader
/// refuses with "Bitmap image is not valid".
Uint8List _bmp24(Image imagen) {
  final ancho = imagen.width;
  final alto = imagen.height;
  final relleno = (4 - (ancho * 3) % 4) % 4;
  final filaBytes = ancho * 3 + relleno;
  const datosOffset = 54;
  final tamanoDatos = filaBytes * alto;
  final bytes = ByteData(datosOffset + tamanoDatos);

  bytes
    ..setUint8(0, 0x42) // 'B'
    ..setUint8(1, 0x4D) // 'M'
    ..setUint32(2, datosOffset + tamanoDatos, Endian.little)
    ..setUint32(10, datosOffset, Endian.little)
    ..setUint32(14, 40, Endian.little) // BITMAPINFOHEADER size
    ..setInt32(18, ancho, Endian.little)
    ..setInt32(22, alto, Endian.little) // positive: bottom-up rows
    ..setUint16(26, 1, Endian.little) // planes
    ..setUint16(28, 24, Endian.little) // bits per pixel
    ..setUint32(30, 0, Endian.little) // BI_RGB, no compression
    ..setUint32(34, tamanoDatos, Endian.little);

  // Bottom-up: the image's last row is written first.
  for (var y = 0; y < alto; y++) {
    final filaOrigen = alto - 1 - y;
    final base = datosOffset + y * filaBytes;
    for (var x = 0; x < ancho; x++) {
      final pixel = imagen.getPixel(x, filaOrigen);
      final p = base + x * 3;
      bytes
        ..setUint8(p, pixel.b.round())
        ..setUint8(p + 1, pixel.g.round())
        ..setUint8(p + 2, pixel.r.round());
    }
  }
  return bytes.buffer.asUint8List();
}

void _guardar(String ruta, List<int> bytes) {
  File(ruta)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes);
  stdout.writeln('  $ruta');
}

void main() {
  final origen = decodePng(File(_logo).readAsBytesSync());
  if (origen == null) {
    stderr.writeln('No se pudo leer $_logo');
    exit(1);
  }
  _escudo = origen.convert(numChannels: 4);

  _guardar(
    'windows/runner/resources/app_icon.ico',
    _ico([16, 32, 48, 64, 128, 256]),
  );
  _guardar('web/favicon.png', encodePng(_cuadrado(32, margen: 0.02)));
  _guardar('web/icons/Icon-192.png', encodePng(_cuadrado(192)));
  _guardar('web/icons/Icon-512.png', encodePng(_cuadrado(512)));
  // Maskable icons get cropped by the OS, so the shield stays in the safe zone.
  _guardar(
    'web/icons/Icon-maskable-192.png',
    encodePng(_cuadrado(192, margen: 0.2, blanco: true)),
  );
  _guardar(
    'web/icons/Icon-maskable-512.png',
    encodePng(_cuadrado(512, margen: 0.2, blanco: true)),
  );
  _guardar('installer/logo_512.png', encodePng(_cuadrado(512)));
  for (final (factor, sufijo) in [(1, ''), (2, '@2x')]) {
    _guardar(
      'installer/asistente_pequeno$sufijo.bmp',
      _bmp24(_panel(55 * factor, 58 * factor, 0.92)),
    );
    _guardar(
      'installer/asistente_grande$sufijo.bmp',
      _bmp24(_panel(164 * factor, 314 * factor, 0.85)),
    );
  }
}
