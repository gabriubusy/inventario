import 'package:inventario/features/recibos/domain/formato_recibo.dart';

abstract interface class AlmacenFormatoRecibo {
  Future<FormatoRecibo> leer();

  Future<void> guardar(FormatoRecibo formato);
}
