import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../models/reporte.dart';
import '../bloc/reportes_bloc.dart';
import '../bloc/reportes_event.dart';
import '../bloc/reportes_state.dart';
import '../repository/reportes_repository.dart';

const _accent = Color(0xFF087F8C);
const _accentSoft = Color(0xFFE1EFF0);

class ReportesPage extends StatelessWidget {
  const ReportesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReportesBloc(
        reportesRepository: ReportesRepository(),
      )..add(const ReportesSuscripcionSolicitada()),
      child: const _ReportesView(),
    );
  }
}

class _ReportesView extends StatelessWidget {
  const _ReportesView();

  @override
  Widget build(BuildContext context) {
    final uidActual = FirebaseAuth.instance.currentUser?.uid ?? '';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          title: const Text('Reportes'),
          actions: [
            IconButton(
              tooltip: 'Cargar reportes de prueba',
              icon: const Icon(Icons.playlist_add_outlined),
              onPressed: () {
                context
                    .read<ReportesBloc>()
                    .add(const ReportesPruebaSolicitados());
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Todos los reportes'),
              Tab(text: 'Mis reportes'),
            ],
          ),
        ),
        body: BlocConsumer<ReportesBloc, ReportesState>(
          listener: (context, state) {
            if (state.mensajeError != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.mensajeError!)),
              );
            } else if (state.mensajeExito != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.mensajeExito!)),
              );
            }
          },
          builder: (context, state) {
            if (state.status == ReportesStatus.cargando ||
                state.status == ReportesStatus.inicial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.status == ReportesStatus.error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off, size: 56, color: _accent),
                      const SizedBox(height: 12),
                      Text(
                        state.mensajeError ?? 'Ocurrió un error al cargar.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: _accent),
                        onPressed: () {
                          context
                              .read<ReportesBloc>()
                              .add(const ReportesSuscripcionSolicitada());
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final todos = state.reportes;
            final misReportes =
                todos.where((r) => r.usuarioId == uidActual).toList();

            return Column(
              children: [
                if (state.cargandoAccion) const LinearProgressIndicator(),
                Expanded(
                  child: TabBarView(
                    children: [
                      _ListaReportes(
                        reportes: todos,
                        mensajeVacio:
                            'Aún no hay reportes registrados. Puedes cargar ejemplos con el ícono superior.',
                      ),
                      _ListaReportes(
                        reportes: misReportes,
                        mensajeVacio: 'Todavía no has registrado reportes.',
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ListaReportes extends StatelessWidget {
  const _ListaReportes({
    required this.reportes,
    required this.mensajeVacio,
  });

  final List<Reporte> reportes;
  final String mensajeVacio;

  @override
  Widget build(BuildContext context) {
    if (reportes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inbox_outlined, size: 64, color: Colors.black38),
              const SizedBox(height: 12),
              Text(
                mensajeVacio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reportes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final reporte = reportes[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              // En el Paso 2 conectaremos aquí la Pantalla de Detalle.
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Seleccionaste: ${reporte.titulo}')),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _accentSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          reporte.categoria,
                          style: const TextStyle(
                            color: _accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: reporte.estatus.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          reporte.estatus.etiqueta,
                          style: TextStyle(
                            color: reporte.estatus.color,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    reporte.titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reporte.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.black87),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          reporte.direccion,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.thumb_up_alt_outlined,
                        size: 15,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${reporte.totalApoyos} apoyos',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatoFecha.format(reporte.fechaCreacion),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}