import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:pdf/widgets.dart' as pw;

/// Fonts, sizes and margins of each receipt paper.
class EstiloReciboPdf {
  const EstiloReciboPdf._({
    required this.cuerpo,
    required this.logo,
    required this.aire,
    required this.margen,
    required this.normal,
    required this.negrita,
  });

  factory EstiloReciboPdf.de(FormatoRecibo formato) => switch (formato) {
    // Monospaced and small, like a till roll.
    FormatoRecibo.termico80 => EstiloReciboPdf._(
      cuerpo: 8,
      logo: 44,
      aire: 4,
      margen: const pw.EdgeInsets.all(12),
      normal: pw.Font.courier(),
      negrita: pw.Font.courierBold(),
    ),
    FormatoRecibo.a5 => EstiloReciboPdf._(
      cuerpo: 11,
      logo: 60,
      aire: 8,
      margen: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 32),
      normal: pw.Font.helvetica(),
      negrita: pw.Font.helveticaBold(),
    ),
  };

  final double cuerpo;
  final double logo;
  final double aire;
  final pw.EdgeInsets margen;
  final pw.Font normal;
  final pw.Font negrita;

  pw.TextStyle estilo({bool negrita = false, double? tamano}) => pw.TextStyle(
    font: negrita ? this.negrita : normal,
    fontSize: tamano ?? cuerpo,
  );
}
