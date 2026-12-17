import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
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