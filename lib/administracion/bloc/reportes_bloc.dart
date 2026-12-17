import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/reporte.dart';
import '../repository/reportes_repository.dart';
import 'reportes_event.dart';
import 'reportes_state.dart';

class ReportesBloc extends Bloc<ReportesEvent, ReportesState> {
  ReportesBloc({required ReportesRepository reportesRepository})
      : _reportesRepository = reportesRepository,
        super(const ReportesState()) {
    on<ReportesSuscripcionSolicitada>(_onSuscripcionSolicitada);
    on<ReportesPruebaSolicitados>(_onPruebaSolicitados);
  }

  final ReportesRepository _reportesRepository;

  Future<void> _onSuscripcionSolicitada(
    ReportesSuscripcionSolicitada event,
    Emitter<ReportesState> emit,
  ) async {
    emit(state.copyWith(status: ReportesStatus.cargando));

    await emit.forEach<List<Reporte>>(
      _reportesRepository.observarReportes(),
      onData: (reportes) => state.copyWith(
        status: ReportesStatus.exito,
        reportes: reportes,
        mensajeError: () => null,
      ),
      onError: (_, __) => state.copyWith(
        status: ReportesStatus.error,
        mensajeError: () =>
            'No se pudieron cargar los reportes. Verifica tu conexión.',
      ),
    );
  }

  Future<void> _onPruebaSolicitados(
    ReportesPruebaSolicitados event,
    Emitter<ReportesState> emit,
  ) async {
    emit(
      state.copyWith(
        cargandoAccion: true,
        mensajeError: () => null,
        mensajeExito: () => null,
      ),
    );

    try {
      await _reportesRepository.cargarReportesDePrueba();
      emit(
        state.copyWith(
          cargandoAccion: false,
          mensajeExito: () => 'Reportes de prueba cargados correctamente.',
        ),
      );
    } on ReportesException catch (e) {
      emit(
        state.copyWith(
          cargandoAccion: false,
          mensajeError: () => e.mensaje,
        ),
      );
    }
  }
}