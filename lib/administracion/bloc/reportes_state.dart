import 'package:equatable/equatable.dart';

import '../../models/reporte.dart';

enum ReportesStatus { inicial, cargando, exito, error }

final class ReportesState extends Equatable {
  const ReportesState({
    this.status = ReportesStatus.inicial,
    this.reportes = const [],
    this.cargandoAccion = false,
    this.mensajeError,
    this.mensajeExito,
  });

  final ReportesStatus status;
  final List<Reporte> reportes;
  final bool cargandoAccion;
  final String? mensajeError;
  final String? mensajeExito;

  ReportesState copyWith({
    ReportesStatus? status,
    List<Reporte>? reportes,
    bool? cargandoAccion,
    String? Function()? mensajeError,
    String? Function()? mensajeExito,
  }) {
    return ReportesState(
      status: status ?? this.status,
      reportes: reportes ?? this.reportes,
      cargandoAccion: cargandoAccion ?? this.cargandoAccion,
      mensajeError: mensajeError != null ? mensajeError() : this.mensajeError,
      mensajeExito: mensajeExito != null ? mensajeExito() : this.mensajeExito,
    );
  }

  @override
  List<Object?> get props => [
        status,
        reportes,
        cargandoAccion,
        mensajeError,
        mensajeExito,
      ];
}