import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UsuarioServicio {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> guardarUsuario(User usuario) async {
    final referencia = _db.collection('usuarios').doc(usuario.uid);

    try {
      await _db.runTransaction((transaction) async {
        final documento = await transaction.get(referencia);

        if (!documento.exists) {
          transaction.set(referencia, {
            'uid': usuario.uid,
            'nombre': usuario.displayName ?? '',
            'correo': usuario.email ?? '',
            'rol': usuario.isAnonymous ? 'invitado' : 'usuario',
            'fechaRegistro': FieldValue.serverTimestamp(),
          });
        }
      });
    } on FirebaseException catch (e) {
      // Sin conexión se entra con el perfil que Firestore guardó localmente.
      if (e.code != 'unavailable') rethrow;
    }
  }

  Stream<String> escucharRol(String uid) {
    return _db.collection('usuarios').doc(uid).snapshots().map((documento) {
      final rol = documento.data()?['rol'];

      if (rol == 'administrador') {
        return 'administrador';
      }

      if (rol == 'usuario') {
        return 'usuario';
      }

      return 'invitado';
    });
  }

  Future<String> obtenerNombre(String uid) async {
    final documento = await _db.collection('usuarios').doc(uid).get();
    return (documento.data()?['nombre'] as String?)?.trim() ?? '';
  }

  Future<void> actualizarNombre(String uid, String nuevoNombre) async {
    final nombreLimpio = nuevoNombre.trim();
    if (nombreLimpio.isEmpty) return;

    // 1. Actualiza el perfil del usuario (cumple affectedKeys().hasOnly(['nombre'])).
    await _db.collection('usuarios').doc(uid).update({
      'nombre': nombreLimpio,
    });

    // 2. Sincroniza displayName en Firebase Auth.
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid == uid) {
      await user.updateDisplayName(nombreLimpio);
    }

    // 3. Actualiza el alias en los comentarios previos del mismo usuario.
    final comentariosPrevios = await _db
        .collection('comentarios')
        .where('uidUsuario', isEqualTo: uid)
        .get();

    if (comentariosPrevios.docs.isNotEmpty) {
      final batch = _db.batch();
      for (final doc in comentariosPrevios.docs) {
        batch.update(doc.reference, {'usuarioNombre': nombreLimpio});
      }
      await batch.commit();
    }
  }

}

class Permisos {
  final String rol;

  const Permisos(this.rol);

  bool get esAdministrador => rol == 'administrador';

  bool get esUsuario => rol == 'usuario';

  bool get esInvitado => rol == 'invitado';

  bool get puedeCrearReportes => esAdministrador || esUsuario;

  bool get puedeComentar => esAdministrador || esUsuario;

  bool get puedeAdministrarCategorias => esAdministrador;

  bool get puedeAdministrarEstatus => esAdministrador;

  bool get puedeModerarReportes => esAdministrador;

  bool get puedeEliminarReportes => esAdministrador;

  bool get puedeConsultarReportes => true;

  bool get puedeConsultarMapa => true;


  
}
