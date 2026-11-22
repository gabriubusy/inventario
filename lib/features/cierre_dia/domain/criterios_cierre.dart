/// The thresholds behind each light of the end-of-day summary.
///
/// Green is done or nothing to do, amber is pending but harmless to
/// close, red is a difference, an overdue payment or an expiry.
///   - Till / vault: not counted yet = amber; counted with a difference =
///     red; counted and matching = green.
///   - Orders waiting: green up to [diasPedidoAmbar] days old, amber
///     beyond, red beyond [diasPedidoRojo].
///   - Payables: any overdue = red, any due within the week = amber.
///   - Expiries: red for expired or within 3 days, amber within 7.
///   - Stock: anything out or low = amber.
///   - Incidents: any open = amber, red when one waits over
///     [diasIncidenciaRojo] days.
///   - Backup: today = green, up to [diasRespaldoAmbar] days = amber, older
///     or never = red.
///   - Profit: negative = red, sales without cost = amber.
abstract final class CriteriosCierre {
  static const diasPedidoAmbar = 3;
  static const diasPedidoRojo = 10;
  static const diasIncidenciaRojo = 7;
  static const diasRespaldoAmbar = 7;
}
