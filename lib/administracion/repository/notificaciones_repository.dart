import 'package:cloud_firestore/cloud_firestore.dart';

import '../../reportes/models/notificacion_model.dart';

class NotificacionesRepository {
  NotificacionesRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _notificacionesRef =>
      _firestore.collection('notificaciones');

  /// Escucha las notificaciones del usuario ordenadas de la más reciente a la más antigua.
  Stream<List<Notificacion>> observarNotificaciones(String uid) {
    return _notificacionesRef
        .where('uidDestino', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final lista = snapshot.docs
              .map((doc) => Notificacion.fromMap(doc.data(), id: doc.id))
              .toList();

          lista.sort((a, b) {
            final fechaA = a.fechaCreacion ?? DateTime.fromMillisecondsSinceEpoch(0);
            final fechaB = b.fechaCreacion ?? DateTime.fromMillisecondsSinceEpoch(0);
            return fechaB.compareTo(fechaA);
          });

          return lista;
        });
  }

  /// Devuelve el conteo en tiempo real de notificaciones no leídas.
  Stream<int> observarConteoNoLeidas(String uid) {
    return observarNotificaciones(uid).map(
      (lista) => lista.where((n) => !n.leida).length,
    );
  }

  Future<void> marcarComoLeida(String notificacionId) async {
    await _notificacionesRef.doc(notificacionId).update({'leida': true});
  }

  Future<void> marcarTodasComoLeidas(String uid) async {
    final pendientes = await _notificacionesRef
        .where('uidDestino', isEqualTo: uid)
        .where('leida', isEqualTo: false)
        .get();

    if (pendientes.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in pendientes.docs) {
      batch.update(doc.reference, {'leida': true});
    }
    await batch.commit();
  }

  Future<void> eliminarNotificacion(String notificacionId) async {
    await _notificacionesRef.doc(notificacionId).delete();
  }
}