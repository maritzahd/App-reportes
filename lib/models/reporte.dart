import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'estatus_reporte.dart';

/// Modelo principal de un reporte ciudadano almacenado en Firestore.
class Reporte extends Equatable {
  const Reporte({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.categoria,
    required this.estatus,
    required this.direccion,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.fechaCreacion,
    this.motivoRechazo,
    this.imagenUrl,
    this.evidenciaResolucionUrl,
    this.latitud,
    this.longitud,
    this.apoyos = const [],
    this.fechaActualizacion,
  });

  final String id;
  final String titulo;
  final String descripcion;
  final String categoria;
  final EstatusReporte estatus;
  final String? motivoRechazo;
  final String? imagenUrl;
  final String? evidenciaResolucionUrl;
  final double? latitud;
  final double? longitud;
  final String direccion;
  final String usuarioId;
  final String usuarioNombre;
  final List<String> apoyos;
  final DateTime fechaCreacion;
  final DateTime? fechaActualizacion;

  int get totalApoyos => apoyos.length;

  factory Reporte.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    final rawCreacion = data['fechaCreacion'];
    final fechaCreacion = rawCreacion is Timestamp
        ? rawCreacion.toDate()
        : DateTime.now();

    final rawActualizacion = data['fechaActualizacion'];
    final fechaActualizacion = rawActualizacion is Timestamp
        ? rawActualizacion.toDate()
        : null;

    final rawApoyos = data['apoyos'];
    final apoyos = rawApoyos is List
        ? rawApoyos.map((e) => e.toString()).toList()
        : <String>[];

    return Reporte(
      id: doc.id,
      titulo: (data['titulo'] as String?) ?? 'Sin título',
      descripcion: (data['descripcion'] as String?) ?? '',
      categoria: (data['categoria'] as String?) ?? 'Otros',
      estatus: EstatusReporte.desdeTexto(data['estatus'] as String?),
      motivoRechazo: data['motivoRechazo'] as String?,
      imagenUrl: data['imagenUrl'] as String?,
      evidenciaResolucionUrl: data['evidenciaResolucionUrl'] as String?,
      latitud: (data['latitud'] as num?)?.toDouble(),
      longitud: (data['longitud'] as num?)?.toDouble(),
      direccion: (data['direccion'] as String?) ?? 'Ubicación no especificada',
      usuarioId: (data['uidUsuario'] as String?) ??(data['usuarioId'] as String?) ??'',
      usuarioNombre: (data['usuarioNombre'] as String?) ?? 'Ciudadano',
      apoyos: apoyos,
      fechaCreacion: fechaCreacion,
      fechaActualizacion: fechaActualizacion,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'titulo': titulo,
      'descripcion': descripcion,
      'categoria': categoria,
      'estatus': estatus.clave,
      'motivoRechazo': motivoRechazo,
      'imagenUrl': imagenUrl,
      'evidenciaResolucionUrl': evidenciaResolucionUrl,
      'latitud': latitud,
      'longitud': longitud,
      'direccion': direccion,
      'uidUsuario': usuarioId,
      'usuarioNombre': usuarioNombre,
      'apoyos': apoyos,
      'totalApoyos': apoyos.length,
      'fechaCreacion': Timestamp.fromDate(fechaCreacion),
      'fechaActualizacion': fechaActualizacion != null
          ? Timestamp.fromDate(fechaActualizacion!)
          : FieldValue.serverTimestamp(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        titulo,
        descripcion,
        categoria,
        estatus,
        motivoRechazo,
        imagenUrl,
        evidenciaResolucionUrl,
        latitud,
        longitud,
        direccion,
        usuarioId,
        usuarioNombre,
        apoyos,
        fechaCreacion,
        fechaActualizacion,
      ];
}