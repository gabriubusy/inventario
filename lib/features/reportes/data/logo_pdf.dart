import 'package:flutter/services.dart';
import 'package:inventario/app/logo_inventario.dart';
import 'package:pdf/widgets.dart' as pw;

Uint8List? _bytes;

/// The shop's shield in a PDF, [alto] points tall.
Future<pw.Widget> logoPdf(double alto) async {
  final datos = _bytes ??= (await rootBundle.load(LogoInventario.ruta)).buffer
      .asUint8List();
  return pw.SizedBox(
    height: alto,
    width: alto * LogoInventario.proporcion,
    child: pw.Image(pw.MemoryImage(datos), fit: pw.BoxFit.contain),
  );
}
