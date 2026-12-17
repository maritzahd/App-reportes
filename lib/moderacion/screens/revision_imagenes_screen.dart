import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../reportes/models/reporte_model.dart';
import '../widgets/tarjeta_revision.dart';

/// Solo para administradores.
class RevisionImagenesScreen extends StatefulWidget {
  const RevisionImagenesScreen({super.key});

  @override
  State<RevisionImagenesScreen> createState() => _RevisionImagenesScreenState();
}

class _RevisionImagenesScreenState extends State<RevisionImagenesScreen> {
  final _coleccion = FirebaseFirestore.instance.collection('reportes');
  late final _enRevision =
      _coleccion.where('moderacion', isEqualTo: 'revision').snapshots();

  Future<void> _resolver(String id, String moderacion) async {
    try {
      await _coleccion.doc(id).update({'moderacion': moderacion});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar la revisión: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revisión de imágenes')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _enRevision,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text('No hay imágenes por revisar.'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final doc in docs)
                TarjetaRevision(
                  reporte: Reporte.fromMap(doc.data(), id: doc.id),
                  onAprobar: () => _resolver(doc.id, 'aprobada'),
                  onRechazar: () => _resolver(doc.id, 'rechazada'),
                ),
            ],
          );
        },
      ),
    );
  }
}
