import 'package:inventario/features/recibos/data/recibo_pdf.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/impresor_recibos.dart';
import 'package:inventario/features/recibos/domain/recibo.dart';
import 'package:printing/printing.dart';

/// Receipts through the system print dialog, where they can also be saved
/// as PDF. The page size is the receipt's own, whatever the dialog offers.
class ImpresorRecibosPdf implements ImpresorRecibos {
  const ImpresorRecibosPdf();

  @override
  Future<bool> imprimir(Recibo recibo, FormatoRecibo formato) =>
      Printing.layoutPdf(
        name: 'Recibo ${recibo.numero}',
        onLayout: (_) => reciboPdf(recibo, formato),
      );
}
