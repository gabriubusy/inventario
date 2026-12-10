import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/core/medio_pago.dart';
import 'package:inventario/features/cierre_dia/domain/accion_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/conteo_de_dinero.dart';
import 'package:inventario/features/cierre_dia/domain/datos_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/fila_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/grupo_cierre.dart';
import 'package:inventario/features/cierre_dia/domain/resumen_cierre_dia.dart';
import 'package:inventario/features/cierre_dia/domain/semaforo.dart';

FilaCierre fila(DatosCierreDia datos, String titulo) =>
    ResumenCierreDia.de(datos).filas
        .firstWhere((f) => f.titulo.startsWith(titulo));

Semaforo luz(DatosCierreDia datos, String titulo) =>
    fila(datos, titulo).semaforo;

void main() {
  group('caja', () {
    test('open and uncounted is amber and offers to count it', () {
      const datos = DatosCierreDia(caja: PeriodoPorContar(debe: 90240));
      final f = fila(datos, 'Caja');
      expect(f.semaforo, Semaforo.ambar);
      expect(f.estado, 'Sin cerrar');
      expect(f.detalle, contains(r'$ 902,40'));
      expect(f.accion, AccionCierre.contarCaja);
    });

    test('counted and matching is green', () {
      const datos = DatosCierreDia(caja: PeriodoContado());
      expect(luz(datos, 'Caja'), Semaforo.verde);
      expect(fila(datos, 'Caja').estado, 'Cuadra');
    });

    test('counted with a difference says how much and where', () {
      const datos = DatosCierreDia(
        caja: PeriodoContado(
          diferencias: {
            MedioPago.efectivoDolares: -100,
            MedioPago.pagoMovil: 25000,
          },
        ),
      );
      expect(luz(datos, 'Caja'), Semaforo.rojo);
      expect(
        fila(datos, 'Caja').detalle,
        r'Faltan $ 1,00 en Efectivo $ · Sobran 250,00 Bs en Pago móvil',
      );
      // And the till is one keystroke away, to look into it.
      expect(fila(datos, 'Caja').accion, AccionCierre.verCaja);
    });

    test('the side panel names the difference too', () {
      final resumen = ResumenCierreDia.de(
        const DatosCierreDia(
          caja: PeriodoContado(diferencias: {MedioPago.efectivoDolares: -100}),
        ),
      );
      expect(
        resumen.paraCerrar.map((p) => p.texto),
        contains(r'La caja cerró con diferencia · Faltan $ 1,00 en Efectivo $'),
      );
    });

    test('never opened is green, unless there were sales', () {
      expect(luz(const DatosCierreDia(), 'Caja'), Semaforo.verde);
      expect(luz(const DatosCierreDia(tickets: 3), 'Caja'), Semaforo.ambar);
    });
  });

  group('bóveda', () {
    test('has no line when the app has no vault', () {
      final filas = ResumenCierreDia.de(const DatosCierreDia()).filas;
      expect(filas.where((f) => f.titulo.startsWith('Bóveda')), isEmpty);
    });

    test('open is amber with its action; counted follows the till rules', () {
      const abierta = DatosCierreDia(boveda: PeriodoPorContar(debe: 431840));
      expect(luz(abierta, 'Bóveda'), Semaforo.ambar);
      expect(fila(abierta, 'Bóveda').accion, AccionCierre.abrirBoveda);
      const cuadra = DatosCierreDia(boveda: PeriodoContado());
      expect(luz(cuadra, 'Bóveda'), Semaforo.verde);
      const falta = DatosCierreDia(
        boveda: PeriodoContado(diferencias: {MedioPago.zelle: -500}),
      );
      expect(luz(falta, 'Bóveda'), Semaforo.rojo);
      expect(
        luz(const DatosCierreDia(boveda: SinPeriodoHoy()), 'Bóveda'),
        Semaforo.verde,
      );
    });
  });

  group('negocio', () {
    test('sold shows tickets, weight and both currencies', () {
      const datos = DatosCierreDia(
        tickets: 31,
        vendido: 61240,
        vendidoBolivares: 2500000,
        gramos: 84500,
      );
      final f = fila(datos, 'Vendido');
      expect(f.valor, r'$ 612,40');
      expect(f.detalle, '31 tickets · 84,5 kg · 25.000,00 Bs');
      expect(f.semaforo, Semaforo.verde);
    });

    test('a day without sales is amber', () {
      expect(luz(const DatosCierreDia(), 'Vendido'), Semaforo.ambar);
    });

    test('profit is sales minus cost minus spending', () {
      const datos = DatosCierreDia(
        tickets: 1,
        vendido: 61240,
        costoVendido: 30000,
        gastos: 12410,
      );
      final f = fila(datos, 'Ganancia');
      expect(f.valor, r'$ 188,30');
      expect(f.semaforo, Semaforo.verde);
    });

    test('a loss is red and sales without cost make it amber', () {
      const perdida = DatosCierreDia(vendido: 1000, gastos: 5000);
      expect(luz(perdida, 'Ganancia'), Semaforo.rojo);
      const incompleta = DatosCierreDia(
        tickets: 2,
        vendido: 5000,
        ventasSinCosto: 2,
      );
      expect(luz(incompleta, 'Ganancia'), Semaforo.ambar);
      expect(fila(incompleta, 'Ganancia').detalle, contains('2 ventas sin'));
    });

    test('spending names the payroll and warns when it beats the sales', () {
      const datos = DatosCierreDia(
        tickets: 1,
        vendido: 10000,
        gastos: 54400,
        cuantosGastos: 3,
        nomina: 40000,
      );
      final f = fila(datos, 'Gastos');
      expect(f.detalle, '3 gastos · nómina \$ 400,00');
      expect(f.semaforo, Semaforo.ambar);
      expect(luz(const DatosCierreDia(), 'Gastos'), Semaforo.verde);
    });
  });

  group('pendientes', () {
    test('orders are green when recent, amber past 3 days, red past 10', () {
      Semaforo conDias(int dias) => luz(
        DatosCierreDia(pedidosPendientes: 2, diasPedidoMasViejo: dias),
        'Pedidos',
      );
      expect(conDias(3), Semaforo.verde);
      expect(conDias(4), Semaforo.ambar);
      expect(conDias(11), Semaforo.rojo);
      expect(luz(const DatosCierreDia(), 'Pedidos'), Semaforo.verde);
    });

    test('payables: overdue is red, due soon is amber, otherwise green', () {
      expect(
        luz(const DatosCierreDia(cuentasVencidas: 1), 'Cuentas'),
        Semaforo.rojo,
      );
      expect(
        luz(const DatosCierreDia(cuentasPorVencer: 2), 'Cuentas'),
        Semaforo.ambar,
      );
      expect(luz(const DatosCierreDia(), 'Cuentas'), Semaforo.verde);
    });

    test('expiries: red within 3 days or expired, amber within the week', () {
      expect(
        luz(const DatosCierreDia(lotesRojos: 1, lotesAmbar: 4), 'Por vencer'),
        Semaforo.rojo,
      );
      expect(
        luz(const DatosCierreDia(lotesAmbar: 1), 'Por vencer'),
        Semaforo.ambar,
      );
      expect(luz(const DatosCierreDia(), 'Por vencer'), Semaforo.verde);
    });

    test('restocking and incidents are amber, red when an incident is old', () {
      expect(luz(const DatosCierreDia(bajos: 1), 'Hay que'), Semaforo.ambar);
      expect(luz(const DatosCierreDia(), 'Hay que'), Semaforo.verde);
      expect(
        luz(const DatosCierreDia(incidenciasAbiertas: 1), 'Incidencias'),
        Semaforo.ambar,
      );
      expect(
        luz(
          const DatosCierreDia(incidenciasAbiertas: 2, incidenciasViejas: 1),
          'Incidencias',
        ),
        Semaforo.rojo,
      );
    });

    test('the backup: today green, up to a week amber, older or never red', () {
      Semaforo conDias(int? dias) => luz(
        DatosCierreDia(respaldoDisponible: true, diasSinRespaldo: dias),
        'Respaldo',
      );
      expect(conDias(0), Semaforo.verde);
      expect(conDias(3), Semaforo.ambar);
      expect(conDias(7), Semaforo.ambar);
      expect(conDias(8), Semaforo.rojo);
      expect(conDias(null), Semaforo.rojo);
    });

    test('has no backup line where backups do not exist', () {
      final filas = ResumenCierreDia.de(const DatosCierreDia()).filas;
      expect(filas.where((f) => f.titulo == 'Respaldo'), isEmpty);
    });
  });

  group('resumen', () {
    test('groups the lines as money, business and pending', () {
      final resumen = ResumenCierreDia.de(
        const DatosCierreDia(boveda: SinPeriodoHoy()),
      );
      expect(resumen.delGrupo(GrupoCierre.dinero), hasLength(2));
      expect(resumen.delGrupo(GrupoCierre.negocio), hasLength(3));
      expect(resumen.delGrupo(GrupoCierre.pendientes), isNotEmpty);
    });

    test('the general light is the worst of all', () {
      expect(
        ResumenCierreDia.de(const DatosCierreDia()).general,
        isNot(Semaforo.rojo),
      );
      expect(
        ResumenCierreDia.de(const DatosCierreDia(cuentasVencidas: 1)).general,
        Semaforo.rojo,
      );
    });

    test(
      '"para cerrar" lists the till, the vault and what is still waiting',
      () {
        final resumen = ResumenCierreDia.de(
          const DatosCierreDia(
            caja: PeriodoPorContar(debe: 100),
            boveda: PeriodoContado(),
            pedidosPendientes: 2,
            respaldoDisponible: true,
            diasSinRespaldo: 2,
          ),
        );
        final textos = [for (final p in resumen.paraCerrar) p.texto];
        expect(textos, [
          'Falta contar la caja',
          'Bóveda cuadra',
          '2 pedidos por recibir',
          'Falta respaldar · hace 2 días',
        ]);
        expect(resumen.paraCerrar.first.semaforo, Semaforo.ambar);
        expect(resumen.paraCerrar[1].semaforo, Semaforo.verde);
        expect(resumen.cajaPorCerrar, isTrue);
      },
    );

    test('pending things never stop the close', () {
      final resumen = ResumenCierreDia.de(
        const DatosCierreDia(
          caja: PeriodoPorContar(debe: 100),
          cuentasVencidas: 3,
          lotesRojos: 2,
        ),
      );
      expect(resumen.cajaPorCerrar, isTrue);
    });

    test('lines with an action are numbered in the order shown', () {
      final resumen = ResumenCierreDia.de(
        const DatosCierreDia(
          caja: PeriodoPorContar(debe: 100),
          boveda: PeriodoPorContar(debe: 100),
          pedidosPendientes: 1,
        ),
      );
      expect(
        [for (final f in resumen.conAccion) f.accion],
        [
          AccionCierre.contarCaja,
          AccionCierre.abrirBoveda,
          AccionCierre.verPedidos,
        ],
      );
    });
  });

  group('diferenciasDeConteo', () {
    test('says what each way of paying was off by', () {
      expect(
        diferenciasDeConteo(
          {MedioPago.efectivoDolares: 100, MedioPago.pagoMovil: 500},
          {MedioPago.efectivoDolares: 100, MedioPago.pagoMovil: 400},
        ),
        {MedioPago.pagoMovil: -100},
      );
    });

    test('a way that was not counted counts as zero', () {
      expect(diferenciasDeConteo({MedioPago.zelle: 300}, const {}), {
        MedioPago.zelle: -300,
      });
      expect(diferenciasDeConteo(const {}, const {}), isEmpty);
    });
  });
}
