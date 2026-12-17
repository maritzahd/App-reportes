import 'package:cloud_firestore/cloud_firestore.dart';

class HistorialEstatus {
  const HistorialEstatus({
    required this.id,
    required this.estatusAnterior,
    required this.estatusNuevo,
    required this.adminUid,
    required this.adminNombre,
    this.comentario = '',
    this.evidenciaUrl,
    this.fecha,
  });

  final String id;
  final String estatusAnterior;
  final String estatusNuevo;
  final String adminUid;
  final String adminNombre;
  final String comentario;
  final String? evidenciaUrl;
  final DateTime? fecha;

  factory HistorialEstatus.fromMap(Map<String, dynamic> map, {String? id}) {
    final fechaRaw = map['fecha'];
    DateTime? fecha;
    if (fechaRaw is Timestamp) {
      fecha = fechaRaw.toDate();
    } else if (fechaRaw is DateTime) {
      fecha = fechaRaw;
    }

    final nombreRaw = (map['adminNombre'] as String?)?.trim();

    return HistorialEstatus(
      id: id ?? (map['id'] as String? ?? ''),
      estatusAnterior: map['estatusAnterior'] as String? ?? 'pendiente',
      estatusNuevo: map['estatusNuevo'] as String? ?? 'pendiente',
      adminUid: map['adminUid'] as String? ?? '',
      adminNombre: (nombreRaw != null && nombreRaw.isNotEmpty)
          ? nombreRaw
          : 'Administrador',
      comentario: map['comentario'] as String? ?? '',
      evidenciaUrl: map['evidenciaUrl'] as String?,
      fecha: fecha,
    );
  }
}