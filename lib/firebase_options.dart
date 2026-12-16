import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    if (defaultTargetPlatform == TargetPlatform.windows) return web;
    throw UnsupportedError('Plataforma no configurada');
  }
  static const web = FirebaseOptions(
    apiKey: 'AIzaSyDqFqGpMJW2t9uPPVu0ULxxdqXrTXuSO6Q',
    appId: '1:155277543256:web:d0090e9d06e8157fe6472d',
    messagingSenderId: '155277543256', projectId: 'app-reportes-e6acf',
    authDomain: 'app-reportes-e6acf.firebaseapp.com',
    storageBucket: 'app-reportes-e6acf.firebasestorage.app');
  static const android = FirebaseOptions(
    apiKey: 'AIzaSyDitGqVzfAZ43mT7EPMofZ3bngqGOmEUzs',
    appId: '1:155277543256:android:8d492601a50883fae6472d',
    messagingSenderId: '155277543256', projectId: 'app-reportes-e6acf',
    storageBucket: 'app-reportes-e6acf.firebasestorage.app');
}
