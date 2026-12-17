import 'package:equatable/equatable.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
import 'reportes_state.dart';

sealed class ReportesEvent extends Equatable {
  const ReportesEvent();

  @override
  List<Object?> get props => [];
}

final class ReportesSuscripcionIniciada extends ReportesEvent {
  const ReportesSuscripcionIniciada();
}

final class ReportesListaRecibida extends ReportesEvent {
  const ReportesListaRecibida(this.reportes);
  final List<Reporte> reportes;

  @override
  List<Object?> get props => [reportes];
}

final class ReportesErrorRecibido extends ReportesEvent {
  const ReportesErrorRecibido(this.mensaje);
  final String mensaje;

  @override
  List<Object?> get props => [mensaje];
}

final class ReportesBusquedaCambiada extends ReportesEvent {
  const ReportesBusquedaCambiada(this.texto);
  final String texto;

  @override
  List<Object?> get props => [texto];
}

final class ReportesCategoriaFiltrada extends ReportesEvent {
  const ReportesCategoriaFiltrada(this.categoria);
  final String? categoria;

  @override
  List<Object?> get props => [categoria];
}

final class ReportesEstatusFiltrado extends ReportesEvent {
  const ReportesEstatusFiltrado(this.estatus);
  final EstatusReporte? estatus;

  @override
  List<Object?> get props => [estatus];
}

final class ReportesFechaFiltrada extends ReportesEvent {
  const ReportesFechaFiltrada(this.rango);
  final FiltroFecha rango;

  @override
  List<Object?> get props => [rango];
}

final class ReportesFiltrosLimpiados extends ReportesEvent {
  const ReportesFiltrosLimpiados();
}