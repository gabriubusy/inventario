import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/core/unidad.dart';
import 'package:inventario/features/configuracion/domain/datos_negocio.dart';
import 'package:inventario/features/recibos/data/recibo_pdf.dart';
import 'package:inventario/features/recibos/domain/formato_recibo.dart';
import 'package:inventario/features/recibos/domain/linea_recibo.dart';
import 'package:inventario/features/recibos/domain/pago_recibo.dart';
import 'package:inventario/features/recibos/domain/recibo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final recibo = Recibo(
    negocio: const DatosNegocio(
      nombre: 'Charcutería La Granja',
      rif: 'J-12345678-9',
    ),
    numero: 'V-004',
    fecha: DateTime(2026, 11, 22, 16, 48),
    lineas: const [
      LineaRecibo(
        producto: 'Queso blanco duro',
        marca: 'Propia',
        unidad: UnidadBase.kg,
        cantidad: 1200,
        importe: 960,
      ),
    ],
    total: 960,
    totalBolivares: 92611,
    tasa: 9647,
    pagos: const [PagoRecibo(medio: MedioPago.efectivoDolares, monto: 1000)],
    vuelto: 40,
    vueltoBolivares: 386,
  );

  for (final formato in FormatoRecibo.values) {
    test('${formato.etiqueta} makes a PDF', () async {
      final bytes = await reciboPdf(recibo, formato);
      expect(bytes, isNotEmpty);
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  }

  test('a credit receipt still makes a PDF', () async {
    final aCredito = Recibo(
      negocio: recibo.negocio,
      numero: 'V-005',
      fecha: recibo.fecha,
      lineas: recibo.lineas,
      total: 960,
      totalBolivares: 92611,
      tasa: 9647,
      pagos: const [PagoRecibo(medio: MedioPago.efectivoDolares, monto: 200)],
      credito: 760,
      cliente: 'Abasto La Esquina',
    );
    for (final formato in FormatoRecibo.values) {
      final bytes = await reciboPdf(aCredito, formato);
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    }
  });

  test('the thermal roll is 80 mm wide and the A5 sheet is not', () async {
    final termico = latin1.decode(
      await reciboPdf(recibo, FormatoRecibo.termico80),
    );
    final a5 = latin1.decode(await reciboPdf(recibo, FormatoRecibo.a5));
    expect(termico, contains('226.77'));
    expect(a5, contains('419.5'));
  });
}
