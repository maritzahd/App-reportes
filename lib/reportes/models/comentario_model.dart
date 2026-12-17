import 'package:cloud_firestore/cloud_firestore.dart';

class Comentario {
  const Comentario({
    required this.id,
    required this.reporteId,
    required this.uidUsuario,
    required this.usuarioNombre,
    required this.texto,
    this.rolUsuario = 'usuario',
    this.editado = false,
    this.fechaCreacion,
  });

  final String id;
  final String reporteId;
  final String uidUsuario;
  final String usuarioNombre;
  final String rolUsuario;
  final String texto;
  final bool editado;
  final DateTime? fechaCreacion;

  factory Comentario.fromMap(Map<String, dynamic> map, {String? id}) {
    final fechaRaw = map['fechaCreacion'];
    DateTime? fecha;
    if (fechaRaw is Timestamp) {
      fecha = fechaRaw.toDate();
    } else if (fechaRaw is DateTime) {
      fecha = fechaRaw;
    }

    final nombreRaw = (map['usuarioNombre'] as String?)?.trim();

    return Comentario(
      id: id ?? (map['id'] as String? ?? ''),
      reporteId: map['reporteId'] as String? ?? '',
      uidUsuario: map['uidUsuario'] as String? ?? '',
      usuarioNombre: (nombreRaw != null && nombreRaw.isNotEmpty)
          ? nombreRaw
          : 'Ciudadano',
      rolUsuario: map['rolUsuario'] as String? ?? 'usuario',
      texto: map['texto'] as String? ?? '',
      editado: map['editado'] as bool? ?? false,
      fechaCreacion: fecha,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reporteId': reporteId,
      'uidUsuario': uidUsuario,
      'usuarioNombre': usuarioNombre,
      'rolUsuario': rolUsuario,
      'texto': texto,
      'editado': editado,
      'fechaCreacion': fechaCreacion != null
          ? Timestamp.fromDate(fechaCreacion!)
          : FieldValue.serverTimestamp(),
    };
  }
}