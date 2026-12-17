import 'package:equatable/equatable.dart';

sealed class ReportesEvent extends Equatable {
  const ReportesEvent();

  @override
  List<Object?> get props => [];
}

/// Inicia la suscripción en tiempo real a los reportes en Firestore.
final class ReportesSuscripcionSolicitada extends ReportesEvent {
  const ReportesSuscripcionSolicitada();
}

/// Solicita insertar reportes de prueba en Firestore.
final class ReportesPruebaSolicitados extends ReportesEvent {
  const ReportesPruebaSolicitados();
}