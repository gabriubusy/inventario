import 'package:inventario/features/recibos/domain/almacen_formato_recibo.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';

/// For tests.
class AlmacenFormatoReciboEnMemoria implements AlmacenFormatoRecibo {
  AlmacenFormatoReciboEnMemoria([this._formato = FormatoRecibo.termico80]);

  FormatoRecibo _formato;

  @override
  Future<FormatoRecibo> leer() async => _formato;

  @override
  Future<void> guardar(FormatoRecibo formato) async => _formato = formato;
}
