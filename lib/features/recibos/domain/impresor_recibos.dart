import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/recibo.dart';

/// Sends a receipt to paper or to a PDF file.
abstract interface class ImpresorRecibos {
  /// Opens the system print dialog; false when it was closed without
  /// printing or saving.
  Future<bool> imprimir(Recibo recibo, FormatoRecibo formato);
}
