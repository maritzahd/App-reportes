import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
import '../repository/reportes_repository.dart';
import 'reportes_page.dart';


const _accent = Color(0xFF087F8C);

class CatalogoEstatusPage extends StatefulWidget {
  const CatalogoEstatusPage({super.key});

  @override
  State<CatalogoEstatusPage> createState() => _CatalogoEstatusPageState();
}

class _CatalogoEstatusPageState extends State<CatalogoEstatusPage> {
  final _estatusRef = FirebaseFirestore.instance.collection('estatus');
  final _reportesRepo = ReportesRepository();
  bool _inicializando = false;

  Future<void> _inicializarCatalogoBase() async {
    setState(() => _inicializando = true);
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (var i = 0; i < EstatusReporte.values.length; i++) {
        final est = EstatusReporte.values[i];
        batch.set(_estatusRef.doc(est.clave), {
          'clave': est.clave,
          'nombre': est.etiqueta,
          'descripcion': est.descripcion,
          'orden': i + 1,
          'activo': true,
        }, SetOptions(merge: true));
      }
      await batch.commit();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catálogo oficial de estatus inicializado.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo inicializar el catálogo: $e')),
      );
    } finally {
      if (mounted) setState(() => _inicializando = false);
    }
  }

  Future<void> _mostrarDialogoEstatus({
    String? docId,
    String nombreInicial = '',
    String descripcionInicial = '',
    int ordenInicial = 7,
  }) async {
    final esEdicion = docId != null;
    final nombreCtrl = TextEditingController(text: nombreInicial);
    final descCtrl = TextEditingController(text: descripcionInicial);
    final formKey = GlobalKey<FormState>();

    final guardado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(esEdicion ? 'Editar estatus' : 'Nuevo estatus'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nombreCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre del estatus',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Ingresa un nombre.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Ingresa una descripción.' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (guardado == true && mounted) {
      final nombre = nombreCtrl.text.trim();
      final desc = descCtrl.text.trim();
      final clave = esEdicion
          ? docId
          : nombre.toLowerCase().replaceAll(RegExp(r'\s+'), '_');

      try {
        await _estatusRef.doc(clave).set({
          'clave': clave,
          'nombre': nombre,
          'descripcion': desc,
          if (!esEdicion) 'orden': ordenInicial,
          if (!esEdicion) 'activo': true,
        }, SetOptions(merge: true));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar el estatus: $e')),
        );
      }
    }

    nombreCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _cambiarActivo(String docId, bool activo) async {
    try {
      await _estatusRef.doc(docId).update({'activo': activo});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo actualizar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Catálogo de estatus'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        onPressed: () => _mostrarDialogoEstatus(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo estatus'),
      ),
      body: StreamBuilder<List<Reporte>>(
        stream: _reportesRepo.observarReportes(),
        builder: (context, reportesSnap) {
          final reportes = reportesSnap.data ?? const <Reporte>[];

          // Cuenta cuántos reportes hay en cada estatus.
          final conteos = <String, int>{};
          for (final r in reportes) {
            final clave = EstatusReporte.desdeTexto(r.estatus).clave;
            conteos[clave] = (conteos[clave] ?? 0) + 1;
          }

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _estatusRef.orderBy('orden').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? const [];

              if (docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.assignment_turned_in_outlined,
                          size: 60,
                          color: _accent,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'El catálogo de estatus aún no está inicializado en Firestore.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                          ),
                          onPressed: _inicializando
                              ? null
                              : _inicializarCatalogoBase,
                          icon: const Icon(Icons.cloud_upload_outlined),
                          label: Text(
                            _inicializando
                                ? 'Inicializando...'
                                : 'Cargar los 6 estatus oficiales',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: docs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final clave = (data['clave'] as String?) ?? doc.id;
                  final nombre = (data['nombre'] as String?) ?? clave;
                  final descripcion = (data['descripcion'] as String?) ?? '';
                  final activo = (data['activo'] as bool?) ?? true;
                  final orden = (data['orden'] as int?) ?? (index + 1);
                  final estVisual = EstatusReporte.desdeTexto(clave);
                  final totalReportes = conteos[clave] ?? 0;

                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFE5ECEC)),
                    ),
                    child: ListTile(
                      onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReportesPage(estatusInicial: estVisual),
                            ),
                          );
                      },
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: estVisual.color.withValues(alpha: 0.15),
                        foregroundColor: estVisual.color,
                        child: Text(
                          '$totalReportes',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              nombre,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: activo ? Colors.black87 : Colors.black38,
                              ),
                            ),
                          ),
                          if (!activo)
                            const Text(
                              'Inactivo',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.black45,
                              ),
                            ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          descripcion,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: () => _mostrarDialogoEstatus(
                              docId: doc.id,
                              nombreInicial: nombre,
                              descripcionInicial: descripcion,
                              ordenInicial: orden,
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                          ),
                          Switch(
                            value: activo,
                            activeThumbColor: _accent,
                            onChanged: (v) => _cambiarActivo(doc.id, v),
                          ),
                
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}