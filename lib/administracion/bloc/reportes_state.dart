import 'package:equatable/equatable.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';

enum ReportesStatus { inicial, cargando, exito, error }

enum FiltroFecha {
  todos('Todas las fechas'),
  hoy('Hoy'),
  ultimos7Dias('Últimos 7 días'),
  ultimos30Dias('Últimos 30 días');

  const FiltroFecha(this.etiqueta);
  final String etiqueta;
}

class ReportesState extends Equatable {
  const ReportesState({
    this.status = ReportesStatus.inicial,
    this.reportes = const [],
    this.busqueda = '',
    this.categoriaFiltro,
    this.estatusFiltro,
    this.filtroFecha = FiltroFecha.todos,
    this.mensajeError,
  });

  final ReportesStatus status;
  final List<Reporte> reportes;
  final String busqueda;
  final String? categoriaFiltro;
  final EstatusReporte? estatusFiltro;
  final FiltroFecha filtroFecha;
  final String? mensajeError;

  bool get tieneFiltrosActivos =>
      busqueda.trim().isNotEmpty ||
      categoriaFiltro != null ||
      estatusFiltro != null ||
      filtroFecha != FiltroFecha.todos;

  // Aplica búsqueda (título, descripción, dirección) y filtros seleccionados.
  List<Reporte> reportesFiltrados({
    String? soloUsuarioId,
    String? uidActual,
    bool esAdministrador = false,
  }) {
    final query = busqueda.trim().toLowerCase();
    final ahora = DateTime.now();

    return reportes.where((r) {
      // Los reportes rechazados solo son visibles para el administrador o su autor.
      final esRechazado =
          EstatusReporte.desdeTexto(r.estatus) == EstatusReporte.rechazado;
      if (esRechazado && !esAdministrador && r.usuarioId != uidActual) {
        return false;
      }

      if (soloUsuarioId != null && r.usuarioId != soloUsuarioId) {
        return false;
      }

      if (query.isNotEmpty) {
        final coincideTexto =
            r.titulo.toLowerCase().contains(query) ||
            r.descripcion.toLowerCase().contains(query) ||
            r.direccion.toLowerCase().contains(query) ||
            r.categoria.toLowerCase().contains(query);
        if (!coincideTexto) return false;
      }

      if (categoriaFiltro != null && r.categoria != categoriaFiltro) {
        return false;
      }

      if (estatusFiltro != null &&
          EstatusReporte.desdeTexto(r.estatus) != estatusFiltro) {
        return false;
      }

      if (filtroFecha != FiltroFecha.todos) {
        final fecha = r.fechaCreacion;
        if (fecha == null) return false;
        final diferencia = ahora.difference(fecha);
        switch (filtroFecha) {
          case FiltroFecha.hoy:
            final esHoy =
                fecha.year == ahora.year &&
                fecha.month == ahora.month &&
                fecha.day == ahora.day;
            if (!esHoy) return false;
          case FiltroFecha.ultimos7Dias:
            if (diferencia.inDays > 7) return false;
          case FiltroFecha.ultimos30Dias:
            if (diferencia.inDays > 30) return false;
          case FiltroFecha.todos:
            break;
        }
      }

      return true;
    }).toList();
  }

  ReportesState copyWith({
    ReportesStatus? status,
    List<Reporte>? reportes,
    String? busqueda,
    String? categoriaFiltro,
    bool limpiarCategoria = false,
    EstatusReporte? estatusFiltro,
    bool limpiarEstatus = false,
    FiltroFecha? filtroFecha,
    String? mensajeError,
    bool limpiarError = false,
  }) {
    return ReportesState(
      status: status ?? this.status,
      reportes: reportes ?? this.reportes,
      busqueda: busqueda ?? this.busqueda,
      categoriaFiltro:
          limpiarCategoria ? null : (categoriaFiltro ?? this.categoriaFiltro),
      estatusFiltro:
          limpiarEstatus ? null : (estatusFiltro ?? this.estatusFiltro),
      filtroFecha: filtroFecha ?? this.filtroFecha,
      mensajeError: limpiarError ? null : (mensajeError ?? this.mensajeError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        reportes,
        busqueda,
        categoriaFiltro,
        estatusFiltro,
        filtroFecha,
        mensajeError,
      ];
}