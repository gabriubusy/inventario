import 'package:inventario/features/clientes/domain/cuenta_por_cobrar.dart';

/// "Vencida hace 4 días", "Vence en 6 días" or "Al día" for a customer that
/// owes nothing; [dias] is days to the due date, negative when past.
String textoEstadoCobro(EstadoCobro estado, int dias) {
  String plural(int n) => n == 1 ? '1 día' : '$n días';
  return switch (estado) {
    EstadoCobro.pagada => 'Al día',
    EstadoCobro.vencida => 'Vencida hace ${plural(-dias)}',
    EstadoCobro.porVencer ||
    EstadoCobro.alDia => dias == 0 ? 'Vence hoy' : 'Vence en ${plural(dias)}',
  };
}
