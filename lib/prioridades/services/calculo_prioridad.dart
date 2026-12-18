import 'dart:math';

import 'package:flutter/material.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';

/// Ordenados de mayor a menor urgencia.
enum Prioridad {
  critica('Crítica', Color(0xFFB91C1C)),
  alta('Alta', Color(0xFFC2410C)),
  media('Media', Color(0xFFA16207)),
  baja('Baja', Color(0xFF0F766E));

  const Prioridad(this.etiqueta, this.color);

  final String etiqueta;
  final Color color;

  static Prioridad desdePuntaje(int puntaje) {
    if (puntaje >= 75) return critica;
    if (puntaje >= 55) return alta;
    if (puntaje >= 35) return media;
    return baja;
  }
}

class ReportePriorizado {
  const ReportePriorizado(this.reporte, this.puntaje);

  final Reporte reporte;
  final int puntaje;

  Prioridad get nivel => Prioridad.desdePuntaje(puntaje);
}

class Zona {
  const Zona({
    required this.latitud,
    required this.longitud,
    required this.reportes,
  });

  final double latitud;
  final double longitud;
  final List<ReportePriorizado> reportes;

  Prioridad get nivel =>
      Prioridad.desdePuntaje(reportes.map((r) => r.puntaje).reduce(max));
}

// Pesos iniciales: el equipo puede ajustarlos.
const _pesoCategoria = {
  'Seguridad': 40,
  'Agua y fugas': 35,
  'Baches y vialidad': 25,
  'Alumbrado público': 25,
  'Basura y limpieza': 15,
};

/// Unos 300 m de lado.
/// shortcut: cuadrícula fija, dos reportes juntos pueden caer en celdas
/// distintas; usar agrupación por distancia si molesta.
(int, int) _celda(Reporte r) =>
    ((r.latitud / 0.003).floor(), (r.longitud / 0.003).floor());

/// Puntúa los reportes activos con ubicación, del más al menos urgente.
List<ReportePriorizado> priorizar(List<Reporte> reportes, {DateTime? ahora}) {
  final hoy = ahora ?? DateTime.now();
  final activos = reportes.where((r) {
    final estatus = EstatusReporte.desdeTexto(r.estatus);
    return estatus != EstatusReporte.resuelto &&
        estatus != EstatusReporte.rechazado &&
        (r.latitud != 0 || r.longitud != 0);
  }).toList();

  final porCelda = <(int, int), int>{};
  for (final r in activos) {
    porCelda.update(_celda(r), (n) => n + 1, ifAbsent: () => 1);
  }

  int puntaje(Reporte r) {
    final dias = hoy.difference(r.fechaCreacion ?? hoy).inDays;
    return (_pesoCategoria[r.categoria] ?? 10) +
        dias.clamp(0, 60) ~/ 3 +
        min(r.totalApoyos, 10) * 3 +
        min(porCelda[_celda(r)]! - 1, 5) * 5;
  }

  return [for (final r in activos) ReportePriorizado(r, puntaje(r))]
    ..sort((a, b) => b.puntaje.compareTo(a.puntaje));
}

List<Zona> agrupar(List<ReportePriorizado> reportes) {
  final celdas = <(int, int), List<ReportePriorizado>>{};
  for (final r in reportes) {
    celdas.putIfAbsent(_celda(r.reporte), () => []).add(r);
  }

  return [
    for (final grupo in celdas.values)
      Zona(
        latitud: grupo.fold(0.0, (s, r) => s + r.reporte.latitud) / grupo.length,
        longitud:
            grupo.fold(0.0, (s, r) => s + r.reporte.longitud) / grupo.length,
        reportes: grupo,
      ),
  ];
}
