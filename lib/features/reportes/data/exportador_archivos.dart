import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:inventario/features/reportes/data/logo_pdf.dart';
import 'package:inventario/features/reportes/data/texto_pdf.dart';
import 'package:inventario/features/reportes/data/xlsx_reporte.dart';
import 'package:inventario/features/reportes/domain/exportador_reportes.dart';
import 'package:inventario/features/reportes/domain/reporte.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// PDF through the print dialog and Excel through a save dialog (a
/// download in the browser).
class ExportadorArchivos implements ExportadorReportes {
  const ExportadorArchivos({this.encabezado});

  static const _altoLogo = 36.0;

  // The print dialog can hand over a format without margins, and then the
  // text sits on the very edge of the sheet.
  static const _margen = pw.EdgeInsets.symmetric(horizontal: 40, vertical: 32);

  /// The shop's details on top of each PDF; read when printing, so a change
  /// in Configuración shows at once.
  final String Function()? encabezado;

  @override
  Future<bool> pdf(Reporte reporte, {required String subtitulo}) =>
      Printing.layoutPdf(
        name: reporte.titulo,
        onLayout: (formato) => _documento(reporte, subtitulo, formato),
      );

  @override
  Future<bool> excel(Reporte reporte, {required String nombre}) async {
    final archivo = XFile.fromData(
      xlsxDeReporte(reporte),
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      name: '$nombre.xlsx',
    );
    if (kIsWeb) {
      await archivo.saveTo('$nombre.xlsx');
      return true;
    }
    final destino = await getSaveLocation(
      suggestedName: '$nombre.xlsx',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Excel', extensions: ['xlsx']),
      ],
    );
    if (destino == null) return false;
    await archivo.saveTo(destino.path);
    return true;
  }

  Future<Uint8List> _documento(
    Reporte reporte,
    String subtitulo,
    PdfPageFormat formato,
  ) async {
    final doc = pw.Document(title: reporte.titulo);
    final negocio = encabezado?.call() ?? '';
    final logo = await logoPdf(_altoLogo);
    doc.addPage(
      pw.MultiPage(
        pageFormat: formato,
        margin: _margen,
        build: (_) => [
          if (negocio.isNotEmpty)
            pw.Text(
              textoLatin(negocio),
              style: const pw.TextStyle(fontSize: 10),
            ),
          pw.Row(
            children: [
              logo,
              pw.SizedBox(width: 8),
              pw.Text(
                textoLatin(reporte.titulo),
                style: const pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.Text(textoLatin(subtitulo)),
          pw.SizedBox(height: 12),
          pw.Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              for (final c in reporte.cifras)
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      textoLatin(c.titulo),
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      textoLatin(c.valor),
                      style: const pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (c.detalle.isNotEmpty)
                      pw.Text(
                        textoLatin(c.detalle),
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: [for (final c in reporte.columnas) textoLatin(c)],
            data: [
              for (final (i, fila) in reporte.filas.indexed)
                [
                  for (final (j, c) in fila.indexed)
                    textoLatin(
                      // Spaces are the only indent a table cell takes.
                      j == 0 && reporte.subfilas.contains(i) ? '   $c' : c,
                    ),
                ],
            ],
            headerStyle: const pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignments: {
              for (final i in reporte.numericas) i: pw.Alignment.centerRight,
            },
          ),
        ],
      ),
    );
    return doc.save();
  }
}
