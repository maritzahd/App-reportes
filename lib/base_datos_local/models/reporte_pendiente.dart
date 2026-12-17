/// Reporte capturado en el dispositivo que todavía no llega al servidor.
class ReportePendiente {
  const ReportePendiente({
    required this.id,
    required this.usuarioId,
    required this.titulo,
    required this.descripcion,
    required this.fotos,
    required this.latitud,
    required this.longitud,
    required this.direccion,
    required this.fecha,
    this.revisado = false,
    this.duplicado = false,
    this.error,
  });

  /// También es el id del documento en Firestore, para no enviarlo dos veces.
  final String id;
  final String usuarioId;
  final String titulo;
  final String descripcion;
  final List<String> fotos;
  final double latitud;
  final double longitud;
  final String direccion;
  final DateTime fecha;

  /// El usuario ya vio los reportes cercanos (o no había) y decidió enviarlo.
  final bool revisado;

  /// Hay reportes cercanos y falta que el usuario decida.
  final bool duplicado;
  final String? error;
}
