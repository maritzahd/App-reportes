import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import '../cache/cache_client.dart';
import '../models/user.dart';

/// Repositorio encargado de gestionar la autenticación
/// de los usuarios mediante Firebase Authentication.
class AuthenticationRepository {
  AuthenticationRepository({
    firebase_auth.FirebaseAuth? firebaseAuth,
    CacheClient? cache,
  }) : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
       _cache = cache ?? CacheClient();

  final firebase_auth.FirebaseAuth _firebaseAuth;
  final CacheClient _cache;

  /// Clave utilizada para guardar el usuario en caché.
  static const String userCacheKey = 'current_user';

  /// Obtiene el usuario actualmente autenticado.
  User get currentUser => _cache.read<User>(key: userCacheKey) ?? User.empty;

  /// Escucha los cambios en el estado de autenticación.
  Stream<User> get user {
    return _firebaseAuth.authStateChanges().map((firebaseUser) {
      final currentUser = firebaseUser == null
          ? User.empty
          : User(
              id: firebaseUser.uid,
              email: firebaseUser.email,
              name: firebaseUser.displayName,
              photo: firebaseUser.photoURL,
            );

      _cache.write<User>(key: userCacheKey, value: currentUser);

      return currentUser;
    });
  }

  /// Registra un usuario con correo y contraseña.
  Future<void> signUp({required String email, required String password}) async {
    try {
      await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw SignUpFailure(_getErrorMessage(e));
    }
  }

  /// Inicia sesión con correo y contraseña.
  Future<void> logInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw LogInFailure(_getErrorMessage(e));
    }
  }

  Future<void> anonymous() async { await _firebaseAuth.signInAnonymously(); }
  Future<void> reset(String email) async { await _firebaseAuth.sendPasswordResetEmail(email: email); }
  Future<void> google() async {
    if (kIsWeb) { await _firebaseAuth.signInWithPopup(firebase_auth.GoogleAuthProvider()); return; }
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('Para iniciar con Google utiliza Chrome.');
    }
    await GoogleSignIn.instance.initialize(serverClientId: '155277543256-nbgh4vmmamsl9m10mt2fhnltg5ofsqkf.apps.googleusercontent.com');
    final account = await GoogleSignIn.instance.authenticate();
    await _firebaseAuth.signInWithCredential(firebase_auth.GoogleAuthProvider.credential(idToken: account.authentication.idToken));
  }
  /// Cierra la sesión del usuario.
  Future<void> logOut() async {
    try {
      await _firebaseAuth.signOut();
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw LogOutFailure(_getErrorMessage(e));
    }
  }

  /// Convierte los errores de Firebase en mensajes comprensibles.
  String _getErrorMessage(firebase_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'operation-not-allowed':
        return 'El acceso con correo y contraseña no está habilitado en Firebase Authentication.';

      case 'email-already-in-use':
        return 'Este correo electrónico ya está registrado.';

      case 'invalid-email':
        return 'El correo electrónico no es válido.';

      case 'weak-password':
        return 'La contraseña es demasiado débil.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'El correo o la contraseña son incorrectos.';

      case 'network-request-failed':
        return 'No hay conexión a Internet.';

      default:
        return e.message ?? 'Ocurrió un error de autenticación.';
    }
  }
}

/// Error producido durante el registro.
class SignUpFailure implements Exception {
  const SignUpFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Error producido durante el inicio de sesión.
class LogInFailure implements Exception {
  const LogInFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Error producido durante el cierre de sesión.
class LogOutFailure implements Exception {
  const LogOutFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
