import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import '../models/reporte_model.dart';
import 'imagen_service.dart';
import 'supabase_almacen_service.dart';

class ReporteCercano {
  final Reporte reporte;
  final double distanciaMetros;

  const ReporteCercano({
    required this.reporte,
    required this.distanciaMetros,
  });
}

class ReporteService {
  ReporteService({
    FirebaseFirestore? db,
    SupabaseAlmacenService? almacen,
    ImagenService? imagenService,
  })  : _db = db ?? FirebaseFirestore.instance,
        _almacen = almacen ?? SupabaseAlmacenService(),
        _imagenService = imagenService ?? ImagenService();

  final FirebaseFirestore _db;
  final SupabaseAlmacenService _almacen;
  final ImagenService _imagenService;

  CollectionReference<Map<String, dynamic>> get _coleccion =>
      _db.collection('reportes');

  /// Comprime las imágenes, las sube a Supabase Storage y guarda el reporte en Firestore.
  Future<Reporte> crearReporte({
    required String usuarioId,
    required String titulo,
    required String descripcion,
    required List<File> imagenes,
    required double latitud,
    required double longitud,
    required String direccion,
    // Con [id] fijo, reintentar el envío no duplica el reporte ni las fotos.
    String? id,
    DateTime? fechaCreacion,
  }) async {
    final List<String> fotosUrls = [];

    for (final (i, imagen) in imagenes.indexed) {
      final comprimida = await _imagenService.comprimirImagen(imagen);
      final url = await _almacen.subirImagen(
        imagen: comprimida,
        usuarioId: usuarioId,
        nombre: id == null ? null : '${id}_$i',
      );
      fotosUrls.add(url);
    }

    final docRef = _coleccion.doc(id);

    final reporte = Reporte(
      id: docRef.id,
      usuarioId: usuarioId,
      titulo: titulo.trim(),
      descripcion: descripcion.trim(),
      fotosUrls: fotosUrls,
      latitud: latitud,
      longitud: longitud,
      direccion: direccion.trim(),
      fechaCreacion: fechaCreacion,
    );

    await docRef.set(reporte.toMap());
    return reporte;
  }

  /// Escucha los reportes ordenados del más reciente al más antiguo.
  Stream<List<Reporte>> obtenerReportes() {
    return _coleccion
        .orderBy('fechaCreacion', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Reporte.fromMap(doc.data(), id: doc.id))
              .toList(),
        );
  }

  /// Actualiza la clasificación (categoría) de un reporte (uso exclusivo de admin).
  Future<void> actualizarCategoria({
    required String reporteId,
    required String categoria,
  }) async {
    await _coleccion.doc(reporteId).update({'categoria': categoria});
  }

  /// Busca reportes dentro de [radioMetros] respecto a las coordenadas indicadas.
  Future<List<ReporteCercano>> buscarReportesCercanos({
    required double latitud,
    required double longitud,
    double radioMetros = 50,
    bool soloActivos = true,
  }) async {
    final deltaLat = (radioMetros / 111000) + 0.0005;

    final snapshot = await _coleccion
        .where('latitud', isGreaterThanOrEqualTo: latitud - deltaLat)
        .where('latitud', isLessThanOrEqualTo: latitud + deltaLat)
        .get();

    final List<ReporteCercano> cercanos = [];

    for (final doc in snapshot.docs) {
      final reporte = Reporte.fromMap(doc.data(), id: doc.id);

      if (soloActivos && reporte.estatus == 'resuelto') {
        continue;
      }

      if (reporte.latitud == 0 && reporte.longitud == 0) {
        continue;
      }

      final distancia = Geolocator.distanceBetween(
        latitud,
        longitud,
        reporte.latitud,
        reporte.longitud,
      );

      if (distancia <= radioMetros) {
        cercanos.add(
          ReporteCercano(reporte: reporte, distanciaMetros: distancia),
        );
      }
    }

    cercanos.sort((a, b) => a.distanciaMetros.compareTo(b.distanciaMetros));
    return cercanos;
  }
}
