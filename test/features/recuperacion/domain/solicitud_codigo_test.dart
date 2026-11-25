import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/recuperacion/domain/solicitud_codigo.dart';

void main() {
  final pedidoEl = DateTime(2026, 11, 25, 10);
  final solicitud = SolicitudCodigo(
    codigo: '123456',
    pedidoEl: pedidoEl,
    expiraEl: pedidoEl.add(SolicitudCodigo.duracion),
  );

  test('is not expired right up to its deadline', () {
    expect(solicitud.expirada(pedidoEl.add(SolicitudCodigo.duracion)), isFalse);
  });

  test('is expired a moment after its deadline', () {
    expect(
      solicitud.expirada(
        pedidoEl.add(SolicitudCodigo.duracion + const Duration(seconds: 1)),
      ),
      isTrue,
    );
  });

  test('one more attempt keeps the same code and deadline', () {
    final conFallo = solicitud.conUnIntentoMas();
    expect(conFallo.intentos, 1);
    expect(conFallo.codigo, solicitud.codigo);
    expect(conFallo.expiraEl, solicitud.expiraEl);
  });
}
