import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
import '../bloc/reportes_bloc.dart';
import '../bloc/reportes_event.dart';
import '../bloc/reportes_state.dart';
import '../repository/reportes_repository.dart';
import 'reporte_detalle_page.dart';
import '../../usuarios/usuario_servicio.dart';
import 'reportes_page.dart';

const _accent = Color(0xFF087F8C);

class ReportesPage extends StatelessWidget {
  const ReportesPage({
    super.key,
    this.estatusInicial,
    this.categoriaInicial,
  });

  final EstatusReporte? estatusInicial;
  final String? categoriaInicial;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      create: (_) => ReportesRepository(),
      child: BlocProvider(
        create: (context) {
          final bloc = ReportesBloc(
            repository: context.read<ReportesRepository>(),
          )..add(const ReportesSuscripcionIniciada());
          if (estatusInicial != null) {
            bloc.add(ReportesEstatusFiltrado(estatusInicial));
          }
          if (categoriaInicial != null) {
            bloc.add(ReportesCategoriaFiltrada(categoriaInicial));
          }
          return bloc;
        },
        child: const _ReportesView(),
      ),
    );
  }
}

class _ReportesView extends StatefulWidget {
  const _ReportesView();

  @override
  State<_ReportesView> createState() => _ReportesViewState();
}

class _ReportesViewState extends State<_ReportesView> {
  final TextEditingController _busquedaController = TextEditingController();

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  void _abrirFiltros(BuildContext context, ReportesState state) {
    final bloc = context.read<ReportesBloc>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        String? categoriaSel = state.categoriaFiltro;
        EstatusReporte? estatusSel = state.estatusFiltro;
        FiltroFecha fechaSel = state.filtroFecha;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Filtrar reportes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                categoriaSel = null;
                                estatusSel = null;
                                fechaSel = FiltroFecha.todos;
                              });
                            },
                            child: const Text('Limpiar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Categoría',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: const Text('Todas'),
                            selected: categoriaSel == null,
                            onSelected: (_) =>
                                setModalState(() => categoriaSel = null),
                          ),
                          for (final cat in categoriasReportes)
                            ChoiceChip(
                              label: Text(cat),
                              selected: categoriaSel == cat,
                              onSelected: (_) =>
                                  setModalState(() => categoriaSel = cat),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Estatus',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: const Text('Todos'),
                            selected: estatusSel == null,
                            onSelected: (_) =>
                                setModalState(() => estatusSel = null),
                          ),
                          for (final est in EstatusReporte.values)
                            ChoiceChip(
                              label: Text(est.etiqueta),
                              selected: estatusSel == est,
                              onSelected: (_) =>
                                  setModalState(() => estatusSel = est),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Fecha',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final rango in FiltroFecha.values)
                            ChoiceChip(
                              label: Text(rango.etiqueta),
                              selected: fechaSel == rango,
                              onSelected: (_) =>
                                  setModalState(() => fechaSel = rango),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () {
                            bloc.add(ReportesCategoriaFiltrada(categoriaSel));
                            bloc.add(ReportesEstatusFiltrado(estatusSel));
                            bloc.add(ReportesFechaFiltrada(fechaSel));
                            Navigator.pop(ctx);
                          },
                          child: const Text('Aplicar filtros'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uidActual = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<String>(
      stream: uidActual != null
          ? UsuarioServicio().escucharRol(uidActual)
          : Stream.value('invitado'),
      initialData: 'invitado',
      builder: (context, rolSnapshot) {
        final permisos = Permisos(rolSnapshot.data ?? 'invitado');

        return DefaultTabController(
          length: 2,
          child: BlocConsumer<ReportesBloc, ReportesState>(
            listener: (context, state) {
              if (state.mensajeError != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.mensajeError!)),
                );
              }
            },
            builder: (context, state) {
              final todos = state.reportesFiltrados(
                uidActual: uidActual,
                esAdministrador: permisos.esAdministrador,
              );
              final misReportes = uidActual == null
                  ? <Reporte>[]
                  : state.reportesFiltrados(
                      soloUsuarioId: uidActual,
                      uidActual: uidActual,
                      esAdministrador: permisos.esAdministrador,
                    );

              return Scaffold(
                appBar: AppBar(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  title: const Text('Reportes'),
                  actions: [
                    IconButton(
                      tooltip: 'Filtrar reportes',
                      onPressed: () => _abrirFiltros(context, state),
                      icon: Badge(
                        isLabelVisible:
                            state.categoriaFiltro != null ||
                            state.estatusFiltro != null ||
                            state.filtroFecha != FiltroFecha.todos,
                        child: const Icon(Icons.filter_list),
                      ),
                    ),
                  ],
                  bottom: const TabBar(
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    indicatorColor: Colors.white,
                    tabs: [
                      Tab(text: 'Todos los reportes'),
                      Tab(text: 'Mis reportes'),
                    ],
                  ),
                ),
                body: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: TextField(
                        controller: _busquedaController,
                        onChanged: (valor) => context
                            .read<ReportesBloc>()
                            .add(ReportesBusquedaCambiada(valor)),
                        decoration: InputDecoration(
                          hintText: 'Buscar por título, categoría o ubicación...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: state.busqueda.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    _busquedaController.clear();
                                    context
                                        .read<ReportesBloc>()
                                        .add(const ReportesBusquedaCambiada(''));
                                  },
                                  icon: const Icon(Icons.close),
                                )
                              : null,
                          filled: true,
                          fillColor: const Color(0xFFF3F6F6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        ),
                      ),
                    ),
                    if (state.tieneFiltrosActivos)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (state.categoriaFiltro != null)
                                    InputChip(
                                      label: Text(state.categoriaFiltro!),
                                      onDeleted: () => context
                                          .read<ReportesBloc>()
                                          .add(const ReportesCategoriaFiltrada(null)),
                                    ),
                                  if (state.estatusFiltro != null)
                                    InputChip(
                                      label: Text(state.estatusFiltro!.etiqueta),
                                      onDeleted: () => context
                                          .read<ReportesBloc>()
                                          .add(const ReportesEstatusFiltrado(null)),
                                    ),
                                  if (state.filtroFecha != FiltroFecha.todos)
                                    InputChip(
                                      label: Text(state.filtroFecha.etiqueta),
                                      onDeleted: () => context
                                          .read<ReportesBloc>()
                                          .add(
                                            const ReportesFechaFiltrada(
                                              FiltroFecha.todos,
                                            ),
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _busquedaController.clear();
                                context
                                    .read<ReportesBloc>()
                                    .add(const ReportesFiltrosLimpiados());
                              },
                              child: const Text('Limpiar'),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: state.status == ReportesStatus.cargando &&
                              state.reportes.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : TabBarView(
                              children: [
                                _ListaReportes(
                                  reportes: todos,
                                  tieneFiltros: state.tieneFiltrosActivos,
                                  mensajeVacio:
                                      'Aún no hay reportes registrados.',
                                ),
                                _ListaReportes(
                                  reportes: misReportes,
                                  tieneFiltros: state.tieneFiltrosActivos,
                                  mensajeVacio:
                                      'Todavía no has creado ningún reporte.',
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ListaReportes extends StatelessWidget {
  const _ListaReportes({
    required this.reportes,
    required this.tieneFiltros,
    required this.mensajeVacio,
  });

  final List<Reporte> reportes;
  final bool tieneFiltros;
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
              Icon(
                tieneFiltros ? Icons.search_off : Icons.inbox_outlined,
                size: 56,
                color: Colors.black38,
              ),
              const SizedBox(height: 12),
              Text(
                tieneFiltros
                    ? 'No se encontraron reportes con esos filtros.'
                    : mensajeVacio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');
    final repository = context.read<ReportesRepository>();

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reportes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final reporte = reportes[index];
        final estatus = EstatusReporte.desdeTexto(reporte.estatus);

        return Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE5ECEC)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReporteDetallePage(
                    reporteInicial: reporte,
                    repository: repository,
                  ),
                ),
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
                          color: const Color(0xFFE1EFF0),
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
                          color: estatus.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          estatus.etiqueta,
                          style: TextStyle(
                            color: estatus.color,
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
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.thumb_up_outlined,
                        size: 15,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${reporte.totalApoyos} apoyos',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        reporte.fechaCreacion != null
                            ? formatoFecha.format(reporte.fechaCreacion!)
                            : 'Sin fecha',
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