import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../reportes/models/reporte_model.dart';
import '../repository/reportes_repository.dart';
import 'reportes_event.dart';
import 'reportes_state.dart';

class ReportesBloc extends Bloc<ReportesEvent, ReportesState> {
  ReportesBloc({required ReportesRepository repository})
      : _repository = repository,
        super(const ReportesState()) {
    on<ReportesSuscripcionIniciada>(_onSuscripcionIniciada);
    on<ReportesListaRecibida>(_onListaRecibida);
    on<ReportesErrorRecibido>(_onErrorRecibido);
    on<ReportesBusquedaCambiada>(_onBusquedaCambiada);
    on<ReportesCategoriaFiltrada>(_onCategoriaFiltrada);
    on<ReportesEstatusFiltrado>(_onEstatusFiltrado);
    on<ReportesFechaFiltrada>(_onFechaFiltrada);
    on<ReportesFiltrosLimpiados>(_onFiltrosLimpiados);
  }

  final ReportesRepository _repository;
  StreamSubscription<List<Reporte>>? _suscripcion;

  Future<void> _onSuscripcionIniciada(
    ReportesSuscripcionIniciada event,
    Emitter<ReportesState> emit,
  ) async {
    emit(state.copyWith(status: ReportesStatus.cargando, limpiarError: true));
    await _suscripcion?.cancel();
    _suscripcion = _repository.observarReportes().listen(
      (reportes) => add(ReportesListaRecibida(reportes)),
      onError: (_) => add(
        const ReportesErrorRecibido(
          'No se pudieron cargar los reportes en tiempo real.',
        ),
      ),
    );
  }

  void _onListaRecibida(
    ReportesListaRecibida event,
    Emitter<ReportesState> emit,
  ) {
    emit(
      state.copyWith(
        status: ReportesStatus.exito,
        reportes: event.reportes,
        limpiarError: true,
      ),
    );
  }

  void _onErrorRecibido(
    ReportesErrorRecibido event,
    Emitter<ReportesState> emit,
  ) {
    emit(
      state.copyWith(
        status: ReportesStatus.error,
        mensajeError: event.mensaje,
      ),
    );
  }

  void _onBusquedaCambiada(
    ReportesBusquedaCambiada event,
    Emitter<ReportesState> emit,
  ) {
    emit(state.copyWith(busqueda: event.texto));
  }

  void _onCategoriaFiltrada(
    ReportesCategoriaFiltrada event,
    Emitter<ReportesState> emit,
  ) {
    emit(
      state.copyWith(
        categoriaFiltro: event.categoria,
        limpiarCategoria: event.categoria == null,
      ),
    );
  }

  void _onEstatusFiltrado(
    ReportesEstatusFiltrado event,
    Emitter<ReportesState> emit,
  ) {
    emit(
      state.copyWith(
        estatusFiltro: event.estatus,
        limpiarEstatus: event.estatus == null,
      ),
    );
  }

  void _onFechaFiltrada(
    ReportesFechaFiltrada event,
    Emitter<ReportesState> emit,
  ) {
    emit(state.copyWith(filtroFecha: event.rango));
  }

  void _onFiltrosLimpiados(
    ReportesFiltrosLimpiados event,
    Emitter<ReportesState> emit,
  ) {
    emit(
      state.copyWith(
        busqueda: '',
        limpiarCategoria: true,
        limpiarEstatus: true,
        filtroFecha: FiltroFecha.todos,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _suscripcion?.cancel();
    return super.close();
  }
}