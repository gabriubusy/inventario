const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// "28 nov".
String textoDiaMes(DateTime fecha) => '${fecha.day} ${_meses[fecha.month - 1]}';

/// What is left, short for a table: "Vencido", "Hoy", "Mañana", "6 días".
String textoQuedan(int dias) => switch (dias) {
  < 0 => 'Vencido',
  0 => 'Hoy',
  1 => 'Mañana',
  _ => '$dias días',
};

/// A sentence for the form: "Vence en 6 días", "Venció hace 2 días".
String textoVence(int dias) => switch (dias) {
  < -1 => 'Venció hace ${-dias} días',
  -1 => 'Venció ayer',
  0 => 'Vence hoy',
  1 => 'Vence mañana',
  _ => 'Vence en $dias días',
};

/// "5 días", "hoy" or "vencida": how the sale hint counts.
String textoDiasPista(int dias) => switch (dias) {
  < 0 => 'vencida',
  0 => 'hoy',
  1 => '1 día',
  _ => '$dias días',
};
