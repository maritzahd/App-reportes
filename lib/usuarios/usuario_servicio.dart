import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UsuarioServicio {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> guardarUsuario(User usuario) async {
    final referencia = _db.collection('usuarios').doc(usuario.uid);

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
