import 'package:flutter/material.dart';

import '../models/reporte_model.dart';
import '../services/reporte_service.dart';

const _accent = Color(0xFF087F8C);

class CategoriasScreen extends StatefulWidget {
  const CategoriasScreen({super.key});

  @override
  State<CategoriasScreen> createState() => _CategoriasScreenState();
}

class _CategoriasScreenState extends State<CategoriasScreen> {
  final ReporteService _reporteService = ReporteService();
  final Set<String> _actualizandoIds = {};
  bool _soloSinClasificar = false;

  Future<void> _cambiarCategoria(String reporteId, String nuevaCategoria) async {
    setState(() => _actualizandoIds.add(reporteId));
    try {
      await _reporteService.actualizarCategoria(
        reporteId: reporteId,
        categoria: nuevaCategoria,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Clasificación actualizada: $nuevaCategoria')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo actualizar: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _actualizandoIds.remove(reporteId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Categorías'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: StreamBuilder<List<Reporte>>(
              stream: _reporteService.obtenerReportes(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Error al cargar reportes: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final todos = snapshot.data ?? const <Reporte>[];
                if (todos.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Aún no hay reportes registrados para clasificar.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final sinClasificar = todos
                    .where((r) => !categoriasReportes.contains(r.categoria))
                    .toList();
                final reportes = _soloSinClasificar ? sinClasificar : todos;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text('Todos (${todos.length})'),
                            selected: !_soloSinClasificar,
                            selectedColor: const Color(0xFFE1EFF0),
                            onSelected: (_) =>
                                setState(() => _soloSinClasificar = false),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(
                              'Sin clasificar (${sinClasificar.length})',
                            ),
                            selected: _soloSinClasificar,
                            selectedColor: const Color(0xFFE1EFF0),
                            onSelected: (_) =>
                                setState(() => _soloSinClasificar = true),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: reportes.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Todos los reportes ya tienen una categoría asignada.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.black54),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: reportes.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final reporte = reportes[index];
                                final ocupando =
                                    _actualizandoIds.contains(reporte.id);
                                final valorActual =
                                    categoriasReportes
                                            .contains(reporte.categoria)
                                        ? reporte.categoria
                                        : null;

                                return Card(
                                  color: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (reporte
                                                .fotosPublicas.isNotEmpty) ...[
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Image.network(
                                                  reporte.fotosPublicas.first,
                                                  width: 56,
                                                  height: 56,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) =>
                                                      Container(
                                                    width: 56,
                                                    height: 56,
                                                    color:
                                                        const Color(0xFFE1EFF0),
                                                    child: const Icon(
                                                      Icons
                                                          .image_not_supported_outlined,
                                                      color: _accent,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                            ],
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    reporte.titulo,
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    reporte.direccion,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.black54,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        DropdownButtonFormField<String>(
                                          key: ValueKey(
                                            '${reporte.id}_${valorActual ?? 'none'}',
                                          ),
                                          initialValue: valorActual,
                                          decoration: InputDecoration(
                                            labelText: 'Clasificación',
                                            hintText: 'Sin clasificar',
                                            prefixIcon: const Icon(
                                              Icons.category_outlined,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                          ),
                                          items: categoriasReportes
                                              .map(
                                                (cat) =>
                                                    DropdownMenuItem<String>(
                                                  value: cat,
                                                  child: Text(cat),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: ocupando
                                              ? null
                                              : (valor) {
                                                  if (valor != null &&
                                                      valor !=
                                                          reporte.categoria) {
                                                    _cambiarCategoria(
                                                      reporte.id,
                                                      valor,
                                                    );
                                                  }
                                                },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}