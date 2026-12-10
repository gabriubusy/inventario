import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/boveda/data/repositorio_boveda_en_memoria.dart';
import 'package:inventario/features/boveda/domain/resultado_registro_boveda.dart';
import 'package:inventario/features/boveda/domain/tipo_registro_boveda.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/caja/data/repositorio_cajas_en_memoria.dart';
import 'package:inventario/features/caja/domain/movimiento_caja.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/gastos/data/repositorio_gastos_en_memoria.dart';
import 'package:inventario/features/gastos/domain/categoria_gasto.dart';
import 'package:inventario/features/salidas/data/repositorio_ventas_en_memoria.dart';

void main() {
  var ahora = DateTime(2026, 11, 20, 8);
  late ControladorGastos gastos;
  late ControladorBoveda boveda;

  setUp(() async {
    ahora = DateTime(2026, 11, 20, 8);
    gastos = ControladorGastos(
      RepositorioGastosEnMemoria(),
      ahora: () => ahora,
    );
    boveda = ControladorBoveda(
      RepositorioBovedaEnMemoria(),
      gastos: gastos,
      ahora: () => ahora,
    );
    await boveda.cargar();
  });

  tearDown(() {
    boveda.dispose();
    gastos.dispose();
  });

  Future<ResultadoRegistroBoveda> mover(
    TipoRegistroBoveda tipo,
    int monto, [
    MedioPago medio = MedioPago.efectivoDolares,
  ]) => boveda.registrar(tipo: tipo, medio: medio, monto: monto);

  test('it starts closed and opens with what there is', () async {
    expect(boveda.abierto, isNull);
    await boveda.abrir({MedioPago.efectivoDolares: 100000, MedioPago.zelle: 0});
    expect(boveda.saldosDe(boveda.abierto!), {
      MedioPago.efectivoDolares: 100000,
    });
  });

  test('opening twice keeps the one already open', () async {
    final primero = await boveda.abrir({MedioPago.efectivoDolares: 5});
    final segundo = await boveda.abrir({MedioPago.efectivoDolares: 99});
    expect(segundo, primero);
  });

  test('nothing is written while the vault is closed', () async {
    expect(await mover(TipoRegistroBoveda.agregar, 500), isA<BovedaSinAbrir>());
  });

  test('adding, payroll and an expense move the balance', () async {
    await boveda.abrir({MedioPago.efectivoDolares: 100000});
    ahora = DateTime(2026, 11, 20, 10);
    await mover(TipoRegistroBoveda.agregar, 50000);
    await mover(TipoRegistroBoveda.nomina, 48000);
    await gastos.registrar(
      categoria: CategoriaGasto.transporte,
      medio: MedioPago.efectivoDolares,
      monto: 3000,
    );
    expect(boveda.saldosDe(boveda.abierto!)[MedioPago.efectivoDolares], 99000);
  });

  test('it never takes out more than there is of a way of paying', () async {
    await boveda.abrir({MedioPago.efectivoDolares: 1000});
    ahora = DateTime(2026, 11, 20, 9);
    final resultado = await mover(TipoRegistroBoveda.quitar, 1001);
    expect(resultado, isA<BovedaSinSaldo>());
    expect((resultado as BovedaSinSaldo).hay, 1000);
    expect(
      await mover(TipoRegistroBoveda.quitar, 1000),
      isA<RegistroBovedaGuardado>(),
    );
  });

  test(
    'a way of paying that was never added has nothing to take out',
    () async {
      await boveda.abrir({MedioPago.efectivoDolares: 1000});
      ahora = DateTime(2026, 11, 20, 9);
      final resultado = await mover(
        TipoRegistroBoveda.nomina,
        1,
        MedioPago.zelle,
      );
      expect(resultado, isA<BovedaSinSaldo>());
    },
  );

  test('only the last hand movement can be undone', () async {
    await boveda.abrir({MedioPago.efectivoDolares: 1000});
    ahora = DateTime(2026, 11, 20, 9);
    final primero = (await mover(
      TipoRegistroBoveda.agregar,
      100,
    ) as RegistroBovedaGuardado).registro;
    final segundo = (await mover(
      TipoRegistroBoveda.agregar,
      200,
    ) as RegistroBovedaGuardado).registro;
    expect(await boveda.deshacerRegistro(primero), isFalse);
    expect(await boveda.deshacerRegistro(segundo), isTrue);
    expect(boveda.saldosDe(boveda.abierto!)[MedioPago.efectivoDolares], 1100);
  });

  test(
    'closing keeps the count, and the next opening starts from it',
    () async {
      await boveda.abrir({MedioPago.efectivoDolares: 1000});
      ahora = DateTime(2026, 11, 20, 20);
      await boveda.cerrar({MedioPago.efectivoDolares: 900}, nota: 'Faltan 1');
      expect(boveda.abierto, isNull);
      expect(boveda.ultimoContado, {MedioPago.efectivoDolares: 900});
    },
  );

  test('a close can be undone until another period opens', () async {
    await boveda.abrir({MedioPago.efectivoDolares: 1000});
    await boveda.cerrar({MedioPago.efectivoDolares: 1000});
    expect(await boveda.deshacerCierre(), isTrue);
    expect(boveda.abierto, isNotNull);
    expect(await boveda.deshacerCierre(), isFalse);
  });

  test('closing the till shows up in the vault', () async {
    final caja = ControladorCaja(
      RepositorioCajasEnMemoria(),
      RepositorioVentasEnMemoria(),
      ahora: () => ahora,
    );
    addTearDown(caja.dispose);
    await caja.cargar();
    final conCaja = ControladorBoveda(
      RepositorioBovedaEnMemoria(),
      caja: caja,
      ahora: () => ahora,
    );
    addTearDown(conCaja.dispose);
    await conCaja.cargar();
    await conCaja.abrir({MedioPago.efectivoDolares: 100000});
    ahora = DateTime(2026, 11, 20, 9);
    await caja.abrir(fondoDolares: 20000, fondoBolivares: 0);
    ahora = DateTime(2026, 11, 20, 20);
    await caja.cerrar({MedioPago.efectivoDolares: 45000});
    final periodo = conCaja.abierto!;
    expect(
      conCaja.movimientosDe(periodo).map((m) => m.tipo),
      contains(TipoMovimientoCaja.cierreCaja),
    );
    expect(conCaja.saldosDe(periodo), {
      MedioPago.efectivoDolares: 100000 - 20000 + 45000,
    });
  });
}
