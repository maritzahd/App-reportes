import 'package:cloud_firestore/cloud_firestore.dart';

const List<String> categoriasReportes = [
  'Baches y vialidad',
  'Alumbrado público',
  'Basura y limpieza',
  'Agua y fugas',
  'Parques y áreas verdes',
  'Seguridad',
  'Otro',
];
class Reporte {
  final String id;
  final String usuarioId;
  final String usuarioNombre;
  final String titulo;
  final String descripcion;
  final List<String> fotosUrls;
  /// 'aprobada', 'revision' o 'rechazada'.
  final String moderacion;
  final double latitud;
  final double longitud;
  final String direccion;
  final String estatus;
  final String categoria;
  final List<String> apoyos;
  final String? motivoRechazo;
  final String? evidenciaResolucionUrl;
  final DateTime? fechaCreacion;

  const Reporte({
    required this.id,
    required this.usuarioId,
    required this.titulo,
    required this.descripcion,
    required this.fotosUrls,
    required this.latitud,
    required this.longitud,
    required this.direccion,
    this.usuarioNombre = 'Ciudadano',
    this.moderacion = 'aprobada',
    this.estatus = 'pendiente',
    this.categoria = 'Sin clasificar',
    this.apoyos = const [],
    this.motivoRechazo,
    this.evidenciaResolucionUrl,
    this.fechaCreacion,
  });

  int get totalApoyos => apoyos.length;

  /// Las fotos marcadas solo las ve el administrador en la pantalla de revisión.
  List<String> get fotosPublicas =>
      moderacion == 'aprobada' ? fotosUrls : const [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuarioId': usuarioId,
      'uidUsuario': usuarioId,
      'usuarioNombre': usuarioNombre,
      'titulo': titulo,
      'descripcion': descripcion,
      'fotosUrls': fotosUrls,
      'moderacion': moderacion,
      // (0, 0) significa sin ubicación: en el servidor se guarda como null.
      'latitud': latitud == 0 && longitud == 0 ? null : latitud,
      'longitud': latitud == 0 && longitud == 0 ? null : longitud,
      'direccion': direccion,
      'estatus': estatus,
      'categoria': categoria,
      'apoyos': apoyos,
      'totalApoyos': apoyos.length,
      if (motivoRechazo != null) 'motivoRechazo': motivoRechazo,
      if (evidenciaResolucionUrl != null)
        'evidenciaResolucionUrl': evidenciaResolucionUrl,
      'fechaCreacion': fechaCreacion != null
          ? Timestamp.fromDate(fechaCreacion!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory Reporte.fromMap(Map<String, dynamic> map, {String? id}) {
    final fechaRaw = map['fechaCreacion'];
    DateTime? fecha;
    if (fechaRaw is Timestamp) {
      fecha = fechaRaw.toDate();
    } else if (fechaRaw is DateTime) {
      fecha = fechaRaw;
    }

    final usuarioNombreRaw = (map['usuarioNombre'] as String?)?.trim();

    return Reporte(
      id: id ?? (map['id'] as String? ?? ''),
      usuarioId: (map['usuarioId'] as String?) ??
          (map['uidUsuario'] as String?) ??
          '',
      usuarioNombre:
          (usuarioNombreRaw != null && usuarioNombreRaw.isNotEmpty)
              ? usuarioNombreRaw
              : 'Ciudadano',
      titulo: map['titulo'] as String? ?? '',
      descripcion: map['descripcion'] as String? ?? '',
      fotosUrls: List<String>.from(map['fotosUrls'] as List? ?? const []),
      moderacion: map['moderacion'] as String? ?? 'aprobada',
      latitud: (map['latitud'] as num?)?.toDouble() ?? 0.0,
      longitud: (map['longitud'] as num?)?.toDouble() ?? 0.0,
      direccion: map['direccion'] as String? ?? '',
      estatus: map['estatus'] as String? ?? 'pendiente',
      categoria: (map['categoria'] as String?)?.isNotEmpty == true
          ? map['categoria'] as String
          : 'Sin clasificar',
      apoyos: List<String>.from(map['apoyos'] as List? ?? const []),
      motivoRechazo: map['motivoRechazo'] as String?,
      evidenciaResolucionUrl: map['evidenciaResolucionUrl'] as String?,
      fechaCreacion: fecha,
    );
  }

  Reporte copyWith({
    String? id,
    String? usuarioId,
    String? usuarioNombre,
    String? titulo,
    String? descripcion,
    List<String>? fotosUrls,
    String? moderacion,
    double? latitud,
    double? longitud,
    String? direccion,
    String? estatus,
    String? categoria,
    List<String>? apoyos,
    String? motivoRechazo,
    String? evidenciaResolucionUrl,
    DateTime? fechaCreacion,
  }) {
    return Reporte(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      usuarioNombre: usuarioNombre ?? this.usuarioNombre,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      fotosUrls: fotosUrls ?? this.fotosUrls,
      moderacion: moderacion ?? this.moderacion,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      direccion: direccion ?? this.direccion,
      estatus: estatus ?? this.estatus,
      categoria: categoria ?? this.categoria,
      apoyos: apoyos ?? this.apoyos,
      motivoRechazo: motivoRechazo ?? this.motivoRechazo,
      evidenciaResolucionUrl:
          evidenciaResolucionUrl ?? this.evidenciaResolucionUrl,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }
}