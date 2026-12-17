import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/estatus_reporte.dart';
import '../../models/reporte.dart';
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
          (snapshot) => snapshot.docs.map(Reporte.fromFirestore).toList(),
        );
  }

/// Carga reportes de prueba cumpliendo las reglas de seguridad de Firestore.
  Future<void> cargarReportesDePrueba() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null || user.isAnonymous) {
        throw const ReportesException(
          'Inicia sesión con una cuenta registrada para cargar reportes.',
        );
      }

      final uidActual = user.uid;
      final nombreActual = user.displayName?.trim().isNotEmpty == true
          ? user.displayName!
          : 'Ciudadano';

      final ahora = DateTime.now();

      final ejemplos = [
        {
          'titulo': 'Bache profundo en calle principal',
          'descripcion':
              'Con las lluvias creció y ocupa casi todo el carril. Varios autos han golpeado la parte inferior.',
          'categoria': 'Baches',
          'estatus': EstatusReporte.pendiente.clave,
          'direccion': 'Av. Revolución Sur, Col. Centro, Zitácuaro',
          'latitud': 19.4361,
          'longitud': -100.3572,
          'uidUsuario': uidActual,
          'usuarioNombre': nombreActual,
          'apoyos': [uidActual],
          'totalApoyos': 1,
          'fechaCreacion': Timestamp.fromDate(
            ahora.subtract(const Duration(days: 3)),
          ),
          'fechaActualizacion': FieldValue.serverTimestamp(),
        },
        {
          'titulo': 'Lámpara apagada frente a la escuela',
          'descripcion':
              'Lleva varias semanas sin encender y la calle queda muy oscura por la mañana y en la noche.',
          'categoria': 'Alumbrado público',
          'estatus': EstatusReporte.pendiente.clave,
          'direccion': 'Calle Hidalgo Poniente #45, Zitácuaro',
          'latitud': 19.4385,
          'longitud': -100.3610,
          'uidUsuario': uidActual,
          'usuarioNombre': nombreActual,
          'apoyos': [uidActual],
          'totalApoyos': 1,
          'fechaCreacion': Timestamp.fromDate(
            ahora.subtract(const Duration(hours: 10)),
          ),
          'fechaActualizacion': FieldValue.serverTimestamp(),
        },
        {
          'titulo': 'Fuga de agua potable en esquina',
          'descripcion':
              'Se desperdicia agua limpia desde ayer por la tarde en la toma de la banqueta.',
          'categoria': 'Agua potable',
          'estatus': EstatusReporte.pendiente.clave,
          'direccion': 'Calle Morelos Norte esq. Leandro Valle',
          'latitud': 19.4402,
          'longitud': -100.3541,
          'uidUsuario': uidActual,
          'usuarioNombre': nombreActual,
          'apoyos': [uidActual],
          'totalApoyos': 1,
          'fechaCreacion': Timestamp.fromDate(
            ahora.subtract(const Duration(days: 1)),
          ),
          'fechaActualizacion': FieldValue.serverTimestamp(),
        },
        {
          'titulo': 'Acumulación de bolsas de basura en lote',
          'descripcion':
              'Personas han dejado residuos fuera del horario de recolección y genera malos olores.',
          'categoria': 'Basura',
          'estatus': EstatusReporte.pendiente.clave,
          'direccion': 'Col. Lomas de Oriente, calle Cedro',
          'latitud': 19.4330,
          'longitud': -100.3490,
          'uidUsuario': uidActual,
          'usuarioNombre': nombreActual,
          'apoyos': [uidActual],
          'totalApoyos': 1,
          'fechaCreacion': Timestamp.fromDate(
            ahora.subtract(const Duration(days: 7)),
          ),
          'fechaActualizacion': FieldValue.serverTimestamp(),
        },
      ];

      final batch = _firestore.batch();
      for (final data in ejemplos) {
        final docRef = _reportesRef.doc();
        batch.set(docRef, data);
      }
      await batch.commit();
    } on ReportesException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ReportesException(_mapearErrorFirestore(e));
    } catch (_) {
      throw const ReportesException(
        'No se pudieron cargar los reportes de prueba. Intenta nuevamente.',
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