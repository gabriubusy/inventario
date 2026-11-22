import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/clientes/domain/cliente.dart';
import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';
import 'package:inventario/features/clientes/domain/deuda_cliente.dart';
import 'package:inventario/features/salidas/domain/venta.dart';

void main() {
  final hoy = DateTime(2026, 11, 20);
  const clientes = [
    Cliente(id: 'a', nombre: 'Abasto La Esquina'),
    Cliente(id: 'b', nombre: 'Panadería El Trigal'),
    Cliente(id: 'c', nombre: 'Carlos Mendoza'),
    Cliente(id: 'd', nombre: 'Ángela'),
  ];
  CuentaPorCobrar cuenta(String cliente, int credito, int dias) =>
      CuentaPorCobrar(
        venta: Venta(
          id: '$cliente$credito$dias',
          fecha: hoy,
          total: credito,
          pagos: const [],
          clienteId: cliente,
          credito: credito,
          vence: hoy.add(Duration(days: dias)),
        ),
        abonos: const [],
      );

  test('sums the debts of a customer and keeps the most urgent status', () {
    final lista = DeudaCliente.de(clientes, [
      cuenta('a', 20000, -4),
      cuenta('a', 22000, 30),
    ], hoy);
    final abasto = lista.first;
    expect(abasto.cliente.id, 'a');
    expect(abasto.debe, 42000);
    expect(abasto.estado, EstadoCobro.vencida);
    expect(abasto.dias, -4);
    expect(abasto.facturas, 2);
  });

  test('overdue customers go first, then due soon, then on time; the biggest first', () {
    final lista = DeudaCliente.de(clientes, [
      cuenta('c', 8650, 12),
      cuenta('b', 21500, 6),
      cuenta('a', 42000, -4),
      cuenta('d', 50, -1),
    ], hoy);
    expect(lista.map((d) => d.cliente.id), ['a', 'd', 'b', 'c']);
  });

  test('customers that owe nothing close the list by name', () {
    final lista = DeudaCliente.de(clientes, [cuenta('c', 8650, 12)], hoy);
    expect(lista.map((d) => d.cliente.nombre), [
      'Carlos Mendoza',
      'Abasto La Esquina',
      'Ángela',
      'Panadería El Trigal',
    ]);
    expect(lista.last.debeAlgo, isFalse);
    expect(lista.last.estado, EstadoCobro.pagada);
  });

  test('a sale already paid does not count as debt', () {
    final pagada = CuentaPorCobrar(
      venta: cuenta('a', 1000, 5).venta,
      abonos: const [],
      reducido: 1000,
    );
    final lista = DeudaCliente.de(clientes, [pagada], hoy);
    expect(lista.every((d) => !d.debeAlgo), isTrue);
  });
}
