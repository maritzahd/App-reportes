import 'package:cloud_firestore/cloud_firestore.dart';

class Notificacion {
  const Notificacion({
    required this.id,
    required this.uidDestino,
    required this.reporteId,
    required this.titulo,
    required this.mensaje,
    this.tipo = 'cambio_estatus',
    this.leida = false,
    this.fechaCreacion,
  });

  final String id;
  final String uidDestino;
  final String reporteId;
  final String titulo;
  final String mensaje;
  final String tipo;
  final bool leida;
  final DateTime? fechaCreacion;

  factory Notificacion.fromMap(Map<String, dynamic> map, {String? id}) {
    final fechaRaw = map['fechaCreacion'];
    DateTime? fecha;
    if (fechaRaw is Timestamp) {
      fecha = fechaRaw.toDate();
    } else if (fechaRaw is DateTime) {
      fecha = fechaRaw;
    }

    return Notificacion(
      id: id ?? (map['id'] as String? ?? ''),
      uidDestino: map['uidDestino'] as String? ?? '',
      reporteId: map['reporteId'] as String? ?? '',
      titulo: map['titulo'] as String? ?? 'Notificación',
      mensaje: map['mensaje'] as String? ?? '',
      tipo: map['tipo'] as String? ?? 'cambio_estatus',
      leida: map['leida'] as bool? ?? false,
      fechaCreacion: fecha,
    );
  }
}