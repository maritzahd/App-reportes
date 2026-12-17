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
  final String titulo;
  final String descripcion;
  final List<String> fotosUrls;
  final double latitud;
  final double longitud;
  final String direccion;
  final String estatus;
  final String categoria;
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
    this.estatus = 'pendiente',
    this.categoria = 'Sin clasificar',
    this.fechaCreacion,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuarioId': usuarioId,
      'titulo': titulo,
      'descripcion': descripcion,
      'fotosUrls': fotosUrls,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
      'estatus': estatus,
      'categoria': categoria,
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

    return Reporte(
      id: id ?? (map['id'] as String? ?? ''),
      usuarioId: map['usuarioId'] as String? ?? '',
      titulo: map['titulo'] as String? ?? '',
      descripcion: map['descripcion'] as String? ?? '',
      fotosUrls: List<String>.from(map['fotosUrls'] as List? ?? const []),
      latitud: (map['latitud'] as num?)?.toDouble() ?? 0.0,
      longitud: (map['longitud'] as num?)?.toDouble() ?? 0.0,
      direccion: map['direccion'] as String? ?? '',
      estatus: map['estatus'] as String? ?? 'pendiente',
      categoria: (map['categoria'] as String?)?.isNotEmpty == true
          ? map['categoria'] as String
          : 'Sin clasificar',
      fechaCreacion: fecha,
    );
  }

  Reporte copyWith({
    String? id,
    String? usuarioId,
    String? titulo,
    String? descripcion,
    List<String>? fotosUrls,
    double? latitud,
    double? longitud,
    String? direccion,
    String? estatus,
    String? categoria,
    DateTime? fechaCreacion,
  }) {
    return Reporte(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      fotosUrls: fotosUrls ?? this.fotosUrls,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      direccion: direccion ?? this.direccion,
      estatus: estatus ?? this.estatus,
      categoria: categoria ?? this.categoria,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }
}
