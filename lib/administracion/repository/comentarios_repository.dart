import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../reportes/models/comentario_model.dart';

class ComentariosException implements Exception {
  const ComentariosException(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}

class ComentariosRepository {
  ComentariosRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  CollectionReference<Map<String, dynamic>> get _comentariosRef =>
      _firestore.collection('comentarios');

  /// Escucha los comentarios de un reporte en tiempo real ordenados por fecha.
  Stream<List<Comentario>> observarComentarios(String reporteId) {
    return _comentariosRef
        .where('reporteId', isEqualTo: reporteId)
        .snapshots()
        .map((snapshot) {
          final lista = snapshot.docs
              .map((doc) => Comentario.fromMap(doc.data(), id: doc.id))
              .toList();

          lista.sort((a, b) {
            final fechaA = a.fechaCreacion ?? DateTime.now();
            final fechaB = b.fechaCreacion ?? DateTime.now();
            return fechaA.compareTo(fechaB);
          });

          return lista;
        });
  }

  /// Agrega un nuevo comentario respetando las reglas de Firestore (uidUsuario).
  Future<void> agregarComentario({
    required String reporteId,
    required String texto,
  }) async {
    final textoLimpio = texto.trim();
    if (textoLimpio.isEmpty) {
      throw const ComentariosException('Escribe un comentario antes de enviar.');
    }

    try {
      final user = _firebaseAuth.currentUser;
      if (user == null || user.isAnonymous) {
        throw const ComentariosException(
          'Inicia sesión con una cuenta registrada para comentar.',
        );
      }

      // Obtiene el nombre y rol reales desde la colección usuarios (Parte 1).
      String nombre = user.displayName?.trim() ?? '';
      String rol = 'usuario';

      final userDoc = await _firestore
          .collection('usuarios')
          .doc(user.uid)
          .get();
      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        final nombreDb = (data['nombre'] as String?)?.trim() ?? '';
        if (nombreDb.isNotEmpty) nombre = nombreDb;
        rol = (data['rol'] as String?) ?? 'usuario';
      }

      if (nombre.isEmpty) {
        nombre = user.email?.split('@').first ?? 'Ciudadano';
      }

      await _comentariosRef.add({
        'reporteId': reporteId,
        'uidUsuario': user.uid,
        'usuarioNombre': nombre,
        'rolUsuario': rol,
        'texto': textoLimpio,
        'editado': false,
        'fechaCreacion': FieldValue.serverTimestamp(),
      });
      // PARA NOTIFICACIONES, esto notifica al autor del reporte si quien comenta es otra persona.
      final reporteDoc = await _firestore
          .collection('reportes')
          .doc(reporteId)
          .get();
      final reporteData = reporteDoc.data();
      final uidAutorReporte =
          (reporteData?['usuarioId'] as String?) ??
          (reporteData?['uidUsuario'] as String?) ??
          '';
      final tituloReporte =
          (reporteData?['titulo'] as String?) ?? 'tu reporte';

      if (uidAutorReporte.isNotEmpty && uidAutorReporte != user.uid) {
        await _firestore.collection('notificaciones').add({
          'uidDestino': uidAutorReporte,
          'reporteId': reporteId,
          'titulo': 'Nuevo comentario en tu reporte',
          'mensaje': '$nombre comentó en "$tituloReporte": $textoLimpio',
          'tipo': 'nuevo_comentario',
          'leida': false,
          'fechaCreacion': FieldValue.serverTimestamp(),
        });
      }
    } on ComentariosException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ComentariosException(_mapearError(e));
    } catch (_) {
      throw const ComentariosException(
        'No se pudo publicar el comentario. Intenta nuevamente.',
      );
    }
  }

  /// Edita el texto de un comentario existente.
  Future<void> editarComentario({
    required String comentarioId,
    required String nuevoTexto,
  }) async {
    final textoLimpio = nuevoTexto.trim();
    if (textoLimpio.isEmpty) {
      throw const ComentariosException('El comentario no puede quedar vacío.');
    }

    try {
      await _comentariosRef.doc(comentarioId).update({
        'texto': textoLimpio,
        'editado': true,
      });
    } on FirebaseException catch (e) {
      throw ComentariosException(_mapearError(e));
    } catch (_) {
      throw const ComentariosException(
        'No se pudo editar el comentario. Intenta nuevamente.',
      );
    }
  }

  /// Elimina un comentario (autor o administrador).
  Future<void> eliminarComentario(String comentarioId) async {
    try {
      await _comentariosRef.doc(comentarioId).delete();
    } on FirebaseException catch (e) {
      throw ComentariosException(_mapearError(e));
    } catch (_) {
      throw const ComentariosException(
        'No se pudo eliminar el comentario. Intenta nuevamente.',
      );
    }
  }

  String _mapearError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'No tienes permisos para realizar esta acción en comentarios.';
      case 'unavailable':
        return 'Sin conexión con el servidor. Verifica tu internet.';
      default:
        return e.message ?? 'Error al procesar el comentario.';
    }
  }
}