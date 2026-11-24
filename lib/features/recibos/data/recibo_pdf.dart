import 'dart:typed_data';

import 'package:inventario/core/dinero.dart';
import 'package:inventario/core/numeros.dart';
import 'package:inventario/features/productos/domain/lista_precio.dart';
import 'package:inventario/features/recibos/data/estilo_recibo_pdf.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/linea_recibo.dart';
import 'package:inventario/features/recibos/domain/recibo.dart';
import 'package:inventario/features/reportes/data/logo_pdf.dart';
import 'package:inventario/features/reportes/data/texto_pdf.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The receipt as PDF bytes: a 80 mm roll as tall as its content, or an A5
/// sheet.
Future<Uint8List> reciboPdf(Recibo recibo, FormatoRecibo formato) async {
  final estilo = EstiloReciboPdf.de(formato);
  final doc = pw.Document(title: 'Recibo ${recibo.numero}');
  final contenido = _contenido(recibo, estilo, await logoPdf(estilo.logo));
  switch (formato) {
    case FormatoRecibo.termico80:
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.roll80,
          margin: estilo.margen,
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: contenido,
          ),
        ),
      );
    case FormatoRecibo.a5:
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a5,
          margin: estilo.margen,
          build: (_) => contenido,
        ),
      );
  }
  return doc.save();
}

String _fecha(DateTime f) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
}

List<pw.Widget> _contenido(Recibo r, EstiloReciboPdf e, pw.Widget logo) {
  pw.Widget texto(String t, {bool negrita = false, double? tamano}) => pw.Text(
    textoLatin(t),
    style: e.estilo(negrita: negrita, tamano: tamano),
  );

  pw.Widget fila(String izquierda, String derecha, {bool negrita = false}) =>
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(child: texto(izquierda, negrita: negrita)),
          pw.SizedBox(width: 6),
          texto(derecha, negrita: negrita),
        ],
      );

  final separador = pw.Padding(
    padding: pw.EdgeInsets.symmetric(vertical: e.aire),
    child: pw.Divider(
      height: 1,
      thickness: 0.5,
      borderStyle: pw.BorderStyle.dashed,
    ),
  );
  final negocio = r.negocio;
  return [
    pw.Center(child: logo),
    pw.SizedBox(height: e.aire),
    if (negocio.nombre.isNotEmpty)
      pw.Center(
        child: texto(negocio.nombre, negrita: true, tamano: e.cuerpo + 2),
      ),
    if (negocio.rif.isNotEmpty) pw.Center(child: texto('RIF ${negocio.rif}')),
    if (negocio.direccion.isNotEmpty)
      pw.Center(child: texto(negocio.direccion)),
    if (negocio.telefono.isNotEmpty) pw.Center(child: texto(negocio.telefono)),
    separador,
    fila('Recibo ${r.numero}', _fecha(r.fecha), negrita: true),
    if (r.lista != ListaPrecio.detal)
      texto('Lista de precios: ${r.lista.etiqueta}'),
    separador,
    for (final linea in r.lineas) ...[
      texto(linea.producto, negrita: true),
      fila(
        _detalle(linea),
        linea.importe == null ? 'sin precio' : formatearDolares(linea.importe!),
      ),
      pw.SizedBox(height: e.aire / 2),
    ],
    separador,
    fila('TOTAL', formatearDolares(r.total), negrita: true),
    if (r.totalBolivares case final bs?)
      fila('En bolívares', formatearBolivares(bs)),
    if (r.tasa case final tasa?)
      texto(
        'Tasa BCV ${formatDecimal(tasa, decimales: decimalesDinero, minDecimales: decimalesDinero)} Bs por \$',
      ),
    separador,
    for (final pago in r.pagos) ...[
      fila('Pagó en ${pago.medio.etiqueta}', pago.textoMonto),
      if (pago.referencia.isNotEmpty) texto('Ref. ${pago.referencia}'),
    ],
    if (r.esACredito) ...[
      if (r.cliente.isNotEmpty) texto('Cliente: ${r.cliente}'),
      fila('A crédito · debe', formatearDolares(r.credito), negrita: true),
    ],
    if (r.tieneVuelto)
      fila(
        'Vuelto',
        '${formatearDolares(r.vuelto)} - ${formatearBolivares(r.vueltoBolivares)}',
        negrita: true,
      ),
    separador,
    pw.Center(child: texto('Gracias por su compra')),
    pw.Center(child: texto('Este recibo no es una factura fiscal')),
  ];
}

String _detalle(LineaRecibo linea) {
  final precio = linea.precioUnitario;
  final cantidad = linea.marca.isEmpty
      ? linea.textoCantidad
      : '${linea.textoCantidad} (${linea.marca})';
  return precio == null ? cantidad : '$cantidad x ${formatearDolares(precio)}';
}
