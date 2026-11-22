import 'package:inventario/features/cierre_dia/domain/resumen_cierre_dia.dart';
import 'package:inventario/features/reportes/domain/reporte.dart';

/// The summary as a plain table, so it prints like any other report.
Reporte reporteDelCierre(ResumenCierreDia resumen) => Reporte(
  titulo: 'Cómo terminó el día',
  cifras: const [],
  columnas: const ['Concepto', 'Estado', 'Detalle'],
  filas: [
    for (final f in resumen.filas)
      [
        f.titulo,
        [?f.valor, if (f.estado.isNotEmpty) f.estado].join(' · '),
        f.detalle,
      ],
  ],
);
