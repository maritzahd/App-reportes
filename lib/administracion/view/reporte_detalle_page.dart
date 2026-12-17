import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../reportes/models/estatus_reporte.dart';
import '../../reportes/models/reporte_model.dart';
import '../repository/reportes_repository.dart';
import '../widgets/seccion_comentarios.dart';
import '../widgets/seccion_gestion_estatus.dart';

const _accent = Color(0xFF087F8C);

class ReporteDetallePage extends StatefulWidget {
  const ReporteDetallePage({
    super.key,
    required this.reporteInicial,
    required this.repository,
  });

  final Reporte reporteInicial;
  final ReportesRepository repository;

  @override
  State<ReporteDetallePage> createState() => _ReporteDetallePageState();
}

class _ReporteDetallePageState extends State<ReporteDetallePage> {
  final PageController _pageController = PageController();
  int _fotoActual = 0;
  bool _procesandoApoyo = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _alternarApoyo(String reporteId) async {
    setState(() => _procesandoApoyo = true);
    try {
      final agregado = await widget.repository.alternarApoyo(reporteId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            agregado
                ? 'Has apoyado este reporte.'
                : 'Se retiró tu apoyo del reporte.',
          ),
        ),
      );
    } on ReportesException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mensaje)),
      );
    } finally {
      if (mounted) {
        setState(() => _procesandoApoyo = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uidActual = FirebaseAuth.instance.currentUser?.uid;
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    return StreamBuilder<Reporte?>(
      stream: widget.repository.observarReportePorId(widget.reporteInicial.id),
      initialData: widget.reporteInicial,
      builder: (context, snapshot) {
        final reporte = snapshot.data ?? widget.reporteInicial;
        final estatus = EstatusReporte.desdeTexto(reporte.estatus);
        final yaApoyo =
            uidActual != null && reporte.apoyos.contains(uidActual);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
            title: const Text('Detalle del reporte'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              _GaleriaFotos(
                fotosUrls: reporte.fotosPublicas,
                pageController: _pageController,
                fotoActual: _fotoActual,
                onPageChanged: (i) => setState(() => _fotoActual = i),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE1EFF0),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            reporte.categoria,
                            style: const TextStyle(
                              color: _accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: estatus.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            estatus.etiqueta,
                            style: TextStyle(
                              color: estatus.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      reporte.titulo,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      estatus.descripcion,
                      style: TextStyle(
                        fontSize: 13,
                        color: estatus.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      elevation: 0,
                      color: const Color(0xFFF4F8F8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            _FilaInfo(
                              icono: Icons.location_on_outlined,
                              etiqueta: 'Ubicación',
                              valor: reporte.direccion.isNotEmpty
                                  ? reporte.direccion
                                  : 'Sin dirección registrada',
                            ),
                            const Divider(height: 20),
                            _FilaInfo(
                              icono: Icons.person_outline,
                              etiqueta: 'Reportado por',
                              valor: reporte.usuarioNombre,
                            ),
                            const Divider(height: 20),
                            _FilaInfo(
                              icono: Icons.calendar_today_outlined,
                              etiqueta: 'Fecha de creación',
                              valor: reporte.fechaCreacion != null
                                  ? formatoFecha.format(reporte.fechaCreacion!)
                                  : 'Sin fecha',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Descripción',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      reporte.descripcion.isNotEmpty
                          ? reporte.descripcion
                          : 'Sin descripción adicional.',
                      style: const TextStyle(fontSize: 15, height: 1.45),
                    ),
                    if (reporte.motivoRechazo != null &&
                        reporte.motivoRechazo!.trim().isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Motivo de rechazo',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red.shade800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(reporte.motivoRechazo!),
                          ],
                        ),
                      ),
                    ],
                    if (reporte.evidenciaResolucionUrl != null &&
                        reporte.evidenciaResolucionUrl!.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Evidencia de resolución',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          reporte.evidenciaResolucionUrl!,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  yaApoyo ? const Color(0xFFE1EFF0) : _accent,
                              foregroundColor:
                                  yaApoyo ? _accent : Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _procesandoApoyo
                                ? null
                                : () => _alternarApoyo(reporte.id),
                            icon: _procesandoApoyo
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    yaApoyo
                                        ? Icons.thumb_up
                                        : Icons.thumb_up_outlined,
                                  ),
                            label: Text(
                              yaApoyo
                                  ? 'Apoyado (${reporte.totalApoyos})'
                                  : 'Apoyar reporte (${reporte.totalApoyos})',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            SeccionGestionEstatus(reporte: reporte,repository: widget.repository,),
            
            SeccionComentarios(reporteId: reporte.id),
            ],
          ),
        );
      },
    );
  }
}

class _GaleriaFotos extends StatelessWidget {
  const _GaleriaFotos({
    required this.fotosUrls,
    required this.pageController,
    required this.fotoActual,
    required this.onPageChanged,
  });

  final List<String> fotosUrls;
  final PageController pageController;
  final int fotoActual;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    if (fotosUrls.isEmpty) {
      return Container(
        height: 180,
        color: const Color(0xFFE1EFF0),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.photo_outlined, size: 48, color: _accent),
              SizedBox(height: 8),
              Text(
                'Este reporte no incluye fotografías',
                style: TextStyle(color: _accent),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        SizedBox(
          height: 250,
          child: PageView.builder(
            controller: pageController,
            itemCount: fotosUrls.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              return Image.network(
                fotosUrls[index],
                fit: BoxFit.cover,
                width: double.infinity,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              );
            },
          ),
        ),
        if (fotosUrls.length > 1)
          Positioned(
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${fotoActual + 1} / ${fotosUrls.length}',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }
}

class _FilaInfo extends StatelessWidget {
  const _FilaInfo({
    required this.icono,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 20, color: _accent),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 2),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}