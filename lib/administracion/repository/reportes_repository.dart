import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'dart:io';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
import '../../reportes/models/historial_estatus_model.dart';
import '../../reportes/services/supabase_almacen_service.dart';
import '../../usuarios/usuario_servicio.dart';

/// Excepción de dominio para traducir errores técnicos de Firestore a mensajes claros.
class ReportesException implements Exception {
  const ReportesException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Capa de datos encargada de consultar y administrar reportes en Cloud Firestore.
class ReportesRepository {
  ReportesRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _reportesRef =>
      _firestore.collection('reportes');

  /// Escucha todos los reportes en tiempo real, del más reciente al más antiguo.
  Stream<List<Reporte>> observarReportes() {
    return _reportesRef
        .orderBy('fechaCreacion', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) => Reporte.fromMap(doc.data(), id: doc.id)).toList(),
        );
  }

  /// Escucha un reporte específico en tiempo real (ideal para la pantalla de detalle).
  Stream<Reporte?> observarReportePorId(String reporteId) {
    return _reportesRef.doc(reporteId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return Reporte.fromMap(doc.data()!, id: doc.id);
    });
  }

  /// Agrega o quita el apoyo del usuario actual usando una transacción segura.
  Future<bool> alternarApoyo(String reporteId) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null || user.isAnonymous) {
        throw const ReportesException(
          'Inicia sesión con una cuenta registrada para apoyar reportes.',
        );
      }

      final docRef = _reportesRef.doc(reporteId);
      var apoyoAgregado = false;

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists || snapshot.data() == null) {
          throw const ReportesException('El reporte ya no existe.');
        }

        final data = snapshot.data()!;
        final apoyos = List<String>.from(data['apoyos'] as List? ?? const []);

        if (apoyos.contains(user.uid)) {
          apoyos.remove(user.uid);
          apoyoAgregado = false;
        } else {
          apoyos.add(user.uid);
          apoyoAgregado = true;
        }

        transaction.update(docRef, {
          'apoyos': apoyos,
          'totalApoyos': apoyos.length,
        });
      });

      return apoyoAgregado;
    } on ReportesException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ReportesException(_mapearErrorFirestore(e));
    } catch (_) {
      throw const ReportesException(
        'No se pudo actualizar tu apoyo. Intenta nuevamente.',
      );
    }
  }

  /// Escucha el historial de cambios de estatus de un reporte en tiempo real.
  Stream<List<HistorialEstatus>> observarHistorialEstatus(String reporteId) {
    return _reportesRef
        .doc(reporteId)
        .collection('historial_estatus')
        .orderBy('fecha', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => HistorialEstatus.fromMap(doc.data(), id: doc.id))
              .toList(),
        );
  }

  /// Actualiza el estatus de un reporte (solo administradores), sube evidencia
  /// a Supabase si existe, guarda el registro en historial_estatus y crea la
  /// notificación para el autor del reporte.
  Future<void> actualizarEstatusReporte({
    required Reporte reporte,
    required EstatusReporte nuevoEstatus,
    String? nota,
    File? imagenEvidencia,
  }) async {
    final notaLimpia = (nota ?? '').trim();

    if (nuevoEstatus == EstatusReporte.rechazado && notaLimpia.isEmpty) {
      throw const ReportesException(
        'Debes indicar el motivo para rechazar el reporte.',
      );
    }

    try {
      final user = _firebaseAuth.currentUser;
      if (user == null || user.isAnonymous) {
        throw const ReportesException(
          'Debes iniciar sesión como administrador para cambiar el estatus.',
        );
      }

      // 1. Sube la foto de evidencia a Supabase 
      String? evidenciaUrl;
      if (imagenEvidencia != null) {
        final almacen = SupabaseAlmacenService();
        evidenciaUrl = await almacen.subirImagen(
          imagen: imagenEvidencia,
          usuarioId: user.uid,
        );
      }

      // 2. Obtiene el nombre del administrador.
      final usuarioServicio = UsuarioServicio();
      String adminNombre = await usuarioServicio.obtenerNombre(user.uid);
      if (adminNombre.isEmpty) {
        adminNombre =
            user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : (user.email?.split('@').first ?? 'Administrador');
      }

      final docRef = _reportesRef.doc(reporte.id);
      final historialRef = docRef.collection('historial_estatus').doc();

      // 3. Prepara los campos a actualizar en el reporte.
      final actualizacion = <String, dynamic>{
        'estatus': nuevoEstatus.clave,
        'fechaActualizacion': FieldValue.serverTimestamp(),
      };

      if (nuevoEstatus == EstatusReporte.rechazado) {
        actualizacion['motivoRechazo'] = notaLimpia;
      } else {
        actualizacion['motivoRechazo'] = FieldValue.delete();
      }

      if (evidenciaUrl != null) {
        actualizacion['evidenciaResolucionUrl'] = evidenciaUrl;
      }

      final batch = _firestore.batch();

      // Actualiza el reporte principal.
      batch.update(docRef, actualizacion);

      // Agrega el registro al historial de estatus.
      batch.set(historialRef, {
        'estatusAnterior': reporte.estatus,
        'estatusNuevo': nuevoEstatus.clave,
        'comentario': notaLimpia,
        'adminUid': user.uid,
        'adminNombre': adminNombre,
        if (evidenciaUrl != null) 'evidenciaUrl': evidenciaUrl,
        'fecha': FieldValue.serverTimestamp(),
      });

      // Genera notificación para el autor del reporte (si existe y no es el mismo admin).
      if (reporte.usuarioId.isNotEmpty && reporte.usuarioId != user.uid) {
        final notifRef = _firestore.collection('notificaciones').doc();
        final estatusLabel = nuevoEstatus.etiqueta;
        batch.set(notifRef, {
          'uidDestino': reporte.usuarioId,
          'reporteId': reporte.id,
          'titulo': 'Actualización en tu reporte',
          'mensaje': notaLimpia.isNotEmpty
              ? '"${reporte.titulo}" cambió a $estatusLabel: $notaLimpia'
              : '"${reporte.titulo}" cambió a $estatusLabel.',
          'tipo': 'cambio_estatus',
          'leida': false,
          'fechaCreacion': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } on ReportesException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ReportesException(_mapearErrorFirestore(e));
    } catch (e) {
      throw ReportesException('No se pudo actualizar el estatus: $e');
    }
  }

  String _mapearErrorFirestore(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'No tienes permisos para acceder a los reportes.';
      case 'unavailable':
        return 'Sin conexión con el servidor. Verifica tu internet.';
      case 'deadline-exceeded':
        return 'La solicitud tardó demasiado. Intenta de nuevo.';
      default:
        return 'Error al comunicarse con la base de datos (${e.code}).';
    }
  }
}