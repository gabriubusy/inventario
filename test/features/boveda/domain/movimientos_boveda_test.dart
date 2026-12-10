import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/domain/filtro_boveda.dart';
import 'package:inventario/features/boveda/domain/movimientos_boveda.dart';
import 'package:inventario/features/boveda/domain/periodo_boveda.dart';
import 'package:inventario/features/boveda/domain/registro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/caja/domain/caja.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/caja/domain/movimientos_caja.dart';
import 'package:inventario/features/gastos/domain/categoria_gasto.dart';
import 'package:inventario/features/gastos/domain/gasto.dart';

void main() {
  DateTime a(int hora) => DateTime(2026, 11, 20, hora);
  final periodo = PeriodoBoveda(
    abierta: a(8),
    fondo: const {MedioPago.efectivoDolares: 100000},
  );

  RegistroBoveda registro(
    TipoRegistroBoveda tipo,
    int monto, {
    int hora = 10,
    String nota = '',
  }) => RegistroBoveda(
    fecha: a(hora),
    tipo: tipo,
    medio: MedioPago.efectivoDolares,
    monto: monto,
    nota: nota,
  );

  test('the opening, hand moves and expenses all land in the vault', () {
    final movimientos = movimientosDeBoveda(
      periodo: periodo,
      registros: [
        registro(TipoRegistroBoveda.agregar, 50000, hora: 9),
        registro(TipoRegistroBoveda.nomina, 48000, hora: 12, nota: 'Quincena'),
      ],
      gastos: [
        Gasto(
          fecha: a(11),
          categoria: CategoriaGasto.transporte,
          medio: MedioPago.efectivoDolares,
          monto: 3000,
        ),
      ],
    );
    expect(movimientos.map((m) => m.tipo), [
      TipoMovimientoCaja.nomina,
      TipoMovimientoCaja.gasto,
      TipoMovimientoCaja.agregar,
      TipoMovimientoCaja.apertura,
    ]);
    expect(saldosDeCaja(movimientos), {
      MedioPago.efectivoDolares: 100000 + 50000 - 48000 - 3000,
    });
  });

  test('a hand movement before the period opened is left out', () {
    final movimientos = movimientosDeBoveda(
      periodo: periodo,
      registros: [registro(TipoRegistroBoveda.quitar, 1000, hora: 7)],
    );
    expect(movimientos.map((m) => m.tipo), [TipoMovimientoCaja.apertura]);
  });

  test('a note names the movement, else its kind does', () {
    final movimientos = movimientosDeBoveda(
      periodo: PeriodoBoveda(abierta: a(8)),
      registros: [
        registro(TipoRegistroBoveda.quitar, 1000, hora: 9, nota: 'Retiro'),
        registro(TipoRegistroBoveda.agregar, 1000),
      ],
    );
    expect(movimientos.map((m) => m.detalle), ['Agregar', 'Retiro']);
  });

  test('the filters keep what comes in, goes out or is payroll', () {
    final movimientos = movimientosDeBoveda(
      periodo: periodo,
      registros: [
        registro(TipoRegistroBoveda.agregar, 500, hora: 9),
        registro(TipoRegistroBoveda.nomina, 400, hora: 10),
      ],
    );
    List<TipoMovimientoCaja> con(FiltroBoveda f) => [
      for (final m in movimientos)
        if (f.acepta(m)) m.tipo,
    ];
    expect(con(FiltroBoveda.todos), hasLength(3));
    expect(con(FiltroBoveda.entra), [TipoMovimientoCaja.agregar]);
    expect(con(FiltroBoveda.sale), [TipoMovimientoCaja.nomina]);
    expect(con(FiltroBoveda.nomina), [TipoMovimientoCaja.nomina]);
  });

  group('the till', () {
    final caja = Caja(
      id: 'c1',
      abierta: a(9),
      fondoDolares: 20000,
      fondoBolivares: 500000,
    );

    test('hands its closing count to the vault', () {
      final movimientos = movimientosDeBoveda(
        periodo: periodo,
        cajas: [
          caja.cerradaCon(
            fecha: a(20),
            contado: const {
              MedioPago.efectivoDolares: 45000,
              MedioPago.efectivoBolivares: 800000,
            },
          ),
        ],
      );
      expect(movimientos.map((m) => m.tipo), [
        TipoMovimientoCaja.cierreCaja,
        TipoMovimientoCaja.fondoCaja,
        TipoMovimientoCaja.apertura,
      ]);
      // The vault lent the drawer its cash and got back what was counted.
      expect(saldosDeCaja(movimientos), {
        MedioPago.efectivoDolares: 100000 - 20000 + 45000,
        MedioPago.efectivoBolivares: -500000 + 800000,
      });
    });

    test('while still open only its cash left the vault', () {
      final movimientos = movimientosDeBoveda(periodo: periodo, cajas: [caja]);
      expect(movimientos.map((m) => m.tipo), [
        TipoMovimientoCaja.fondoCaja,
        TipoMovimientoCaja.apertura,
      ]);
      expect(saldosDeCaja(movimientos)[MedioPago.efectivoDolares], 80000);
    });

    test('a closing outside the period is left out', () {
      final movimientos = movimientosDeBoveda(
        periodo: PeriodoBoveda(abierta: a(10)),
        cajas: [
          Caja(id: 'c0', abierta: a(7), fondoDolares: 1000).cerradaCon(
            fecha: a(8),
            contado: const {MedioPago.efectivoDolares: 3000},
          ),
        ],
      );
      expect(movimientos, isEmpty);
    });

    test('its closing counts as money coming in', () {
      final movimientos = movimientosDeBoveda(
        periodo: periodo,
        cajas: [
          Caja(id: 'c2', abierta: a(9)).cerradaCon(
            fecha: a(20),
            contado: const {MedioPago.efectivoDolares: 45000},
          ),
        ],
      );
      final cierre = movimientos.firstWhere(
        (m) => m.tipo == TipoMovimientoCaja.cierreCaja,
      );
      expect(FiltroBoveda.entra.acepta(cierre), isTrue);
      expect(FiltroBoveda.sale.acepta(cierre), isFalse);
    });
  });
}
