import 'package:inventario/core/fechas.dart';

/// Where backups go and when to remind about them; kept per computer.
class AjustesRespaldo {
  const AjustesRespaldo({
    this.carpeta,
    this.diasRecordatorio = 7,
    this.ultimo,
    this.pospuestoHasta,
    this.automatico = true,
    this.carpetaExtra,
    this.huellaContrasena,
  });

  /// Null until the user picks one (the first Ctrl+B asks).
  final String? carpeta;
  final int diasRecordatorio;

  /// When the last backup was made; null when there was never one.
  final DateTime? ultimo;

  /// "Mañana" on the reminder hides it until this day.
  final DateTime? pospuestoHasta;

  /// The app backs itself up every [diasRecordatorio] days.
  final bool automatico;

  /// A second folder every backup is also copied to, e.g. one a cloud
  /// service keeps in sync; null when there is none.
  final String? carpetaExtra;

  /// PBKDF2 print of the password that protects new backups; the password
  /// itself is never kept. Null when backups are not protected.
  final String? huellaContrasena;

  bool get protegido => huellaContrasena != null;

  /// Days since the last backup; null when there was never one.
  int? diasSinRespaldo(DateTime hoy) {
    final ultimo = this.ultimo;
    return ultimo == null ? null : diasEntre(ultimo, hoy);
  }

  /// Never backed up, or not within the chosen days.
  bool hayQueRespaldar(DateTime hoy) {
    final dias = diasSinRespaldo(hoy);
    return dias == null || dias >= diasRecordatorio;
  }

  /// The home screen shows the reminder: never backed up, or not within the
  /// chosen days, and not put off for today.
  bool hayQueRecordar(DateTime hoy) {
    final pospuesto = pospuestoHasta;
    if (pospuesto != null && diasEntre(hoy, pospuesto) >= 0) return false;
    final dias = diasSinRespaldo(hoy);
    return dias == null || dias >= diasRecordatorio;
  }

  AjustesRespaldo copyWith({
    String? carpeta,
    int? diasRecordatorio,
    DateTime? ultimo,
    DateTime? pospuestoHasta,
    bool? automatico,
    String? carpetaExtra,
    bool sinCarpetaExtra = false,
    String? huellaContrasena,
    bool sinContrasena = false,
  }) => AjustesRespaldo(
    carpeta: carpeta ?? this.carpeta,
    diasRecordatorio: diasRecordatorio ?? this.diasRecordatorio,
    ultimo: ultimo ?? this.ultimo,
    pospuestoHasta: pospuestoHasta ?? this.pospuestoHasta,
    automatico: automatico ?? this.automatico,
    carpetaExtra: sinCarpetaExtra ? null : carpetaExtra ?? this.carpetaExtra,
    huellaContrasena: sinContrasena
        ? null
        : huellaContrasena ?? this.huellaContrasena,
  );

  @override
  bool operator ==(Object other) =>
      other is AjustesRespaldo &&
      other.carpeta == carpeta &&
      other.diasRecordatorio == diasRecordatorio &&
      other.ultimo == ultimo &&
      other.pospuestoHasta == pospuestoHasta &&
      other.automatico == automatico &&
      other.carpetaExtra == carpetaExtra &&
      other.huellaContrasena == huellaContrasena;

  @override
  int get hashCode => Object.hash(
    carpeta,
    diasRecordatorio,
    ultimo,
    pospuestoHasta,
    automatico,
    carpetaExtra,
    huellaContrasena,
  );
}
