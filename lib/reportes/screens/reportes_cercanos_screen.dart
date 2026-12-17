import 'package:flutter/material.dart';

import '../services/reporte_service.dart';
import '../services/ubicacion_service.dart';

const _accent = Color(0xFF087F8C);
const double _radioMetros = 50;

class ReportesCercanosScreen extends StatefulWidget {
  const ReportesCercanosScreen({super.key});

  @override
  State<ReportesCercanosScreen> createState() =>
      _ReportesCercanosScreenState();
}

class _ReportesCercanosScreenState extends State<ReportesCercanosScreen> {
  final ReporteService _reporteService = ReporteService();
  final UbicacionService _ubicacionService = UbicacionService();

  bool _cargando = true;
  String? _error;
  UbicacionObtenida? _ubicacion;
  List<ReporteCercano> _cercanos = const [];

  @override
  void initState() {
    super.initState();
    _cargarCercanos();
  }

  Future<void> _cargarCercanos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final ubicacion = await _ubicacionService.obtenerUbicacionActual();
      final cercanos = await _reporteService.buscarReportesCercanos(
        latitud: ubicacion.latitud,
        longitud: ubicacion.longitud,
        radioMetros: _radioMetros,
      );

      if (!mounted) return;
      setState(() {
        _ubicacion = ubicacion;
        _cercanos = cercanos;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Reportes cercanos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _cargando ? null : _cargarCercanos,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_off_outlined, size: 56, color: _accent),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _accent),
                onPressed: _cargarCercanos,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _cargarCercanos,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE1EFF0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.radar, color: _accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Radio de búsqueda: 50 metros',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _accent,
                        ),
                      ),
                      if (_ubicacion != null)
                        Text(
                          _ubicacion!.direccion,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_cercanos.isEmpty)
            Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline, size: 48, color: _accent),
                    SizedBox(height: 12),
                    Text(
                      'No hay reportes activos a menos de 50 metros de tu ubicación.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            for (final item in _cercanos) ...[
              _TarjetaReporteCercano(item: item),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _TarjetaReporteCercano extends StatelessWidget {
  final ReporteCercano item;

  const _TarjetaReporteCercano({required this.item});

  @override
  Widget build(BuildContext context) {
    final reporte = item.reporte;
    final metros = item.distanciaMetros.round();

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (reporte.fotosPublicas.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      reporte.fotosPublicas.first,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 60,
                        height: 60,
                        color: const Color(0xFFE1EFF0),
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: _accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reporte.titulo,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reporte.direccion,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
                    'A $metros m',
                    style: const TextStyle(
                      color: _accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              reporte.descripcion,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  backgroundColor: const Color(0xFFE1EFF0),
                  side: BorderSide.none,
                  label: Text(reporte.categoria),
                ),
                Chip(
                  side: BorderSide.none,
                  label: Text(reporte.estatus),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
