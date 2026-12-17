import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/reporte_model.dart';
import '../services/reporte_service.dart';
import '../services/ubicacion_service.dart';
import '../../administracion/repository/reportes_repository.dart';
import '../../administracion/view/reporte_detalle_page.dart';
import '../models/estatus_reporte.dart';

const _accent = Color(0xFF087F8C);
const _puntoPorDefecto = LatLng(19.4326, -99.1332);

class MapaReportesScreen extends StatefulWidget {
  const MapaReportesScreen({super.key});

  @override
  State<MapaReportesScreen> createState() => _MapaReportesScreenState();
}

class _MapaReportesScreenState extends State<MapaReportesScreen> {
  final MapController _mapController = MapController();
  final ReporteService _reporteService = ReporteService();
  final UbicacionService _ubicacionService = UbicacionService();
  final ReportesRepository _reportesRepository = ReportesRepository();

  LatLng? _ubicacionUsuario;
  bool _centrando = false;
  bool _centroInicialAplicado = false;

  @override
  void initState() {
    super.initState();
    _centrarEnMiUbicacion(silencioso: true);
  }

  Future<void> _centrarEnMiUbicacion({bool silencioso = false}) async {
    setState(() => _centrando = true);
    try {
      final actual = await _ubicacionService.obtenerUbicacionActual();
      if (!mounted) return;
      final punto = LatLng(actual.latitud, actual.longitud);
      setState(() {
        _ubicacionUsuario = punto;
        _centroInicialAplicado = true;
      });
      _mapController.move(punto, 14.5);
    } catch (e) {
      if (!mounted || silencioso) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() => _centrando = false);
      }
    }
  }

  void _mostrarDetalleReporte(Reporte reporte) {
    final estatus = EstatusReporte.desdeTexto(reporte.estatus);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (reporte.fotosPublicas.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      reporte.fotosPublicas.first,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 120,
                        color: const Color(0xFFE1EFF0),
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: _accent,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  reporte.titulo,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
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
                      backgroundColor: estatus.color.withValues(alpha: 0.14),
                      side: BorderSide.none,
                      label: Text(
                        estatus.etiqueta,
                        style: TextStyle(
                          color: estatus.color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: _accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        reporte.direccion,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  reporte.descripcion,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReporteDetallePage(
                            reporteInicial: reporte,
                            repository: _reportesRepository,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Ver detalle completo'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Mapa de reportes'),
      ),
      body: StreamBuilder<List<Reporte>>(
        stream: _reporteService.obtenerReportes(),
        builder: (context, snapshot) {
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

          final reportes = (snapshot.data ?? const <Reporte>[])
              .where((r) => r.latitud != 0 || r.longitud != 0)
              .toList();

          if (!_centroInicialAplicado && reportes.isNotEmpty) {
            _centroInicialAplicado = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _mapController.move(
                  LatLng(reportes.first.latitud, reportes.first.longitud),
                  13.5,
                );
              }
            });
          }

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: reportes.isNotEmpty
                      ? LatLng(reportes.first.latitud, reportes.first.longitud)
                      : _puntoPorDefecto,
                  initialZoom: 13.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.reportes.ciudadanos',
                  ),
                  MarkerLayer(
                    markers: [
                      ...reportes.map(
                        (reporte) => Marker(
                          point: LatLng(reporte.latitud, reporte.longitud),
                          width: 42,
                          height: 42,
                          alignment: Alignment.topCenter,
                          child: GestureDetector(
                            onTap: () => _mostrarDetalleReporte(reporte),
                            child: const Icon(
                              Icons.location_pin,
                              color: _accent,
                              size: 42,
                            ),
                          ),
                        ),
                      ),
                      if (_ubicacionUsuario != null)
                        Marker(
                          point: _ubicacionUsuario!,
                          width: 42,
                          height: 42,
                          alignment: Alignment.topCenter,
                          child: const Icon(
                            Icons.person_pin_circle,
                            color: Colors.red,
                            size: 42,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.place_outlined, size: 18, color: _accent),
                      const SizedBox(width: 6),
                      Text(
                        snapshot.connectionState == ConnectionState.waiting
                            ? 'Cargando...'
                            : '${reportes.length} reportes',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: FloatingActionButton.small(
                  heroTag: 'btn_centrar_mapa_reportes',
                  backgroundColor: Colors.white,
                  foregroundColor: _accent,
                  tooltip: 'Mi ubicación',
                  onPressed:
                      _centrando ? null : () => _centrarEnMiUbicacion(),
                  child: _centrando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Vista previa compacta del mapa de reportes para la pantalla de inicio.
class MapaReportesPreview extends StatelessWidget {
  final VoidCallback onTap;

  const MapaReportesPreview({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final service = ReporteService();

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            StreamBuilder<List<Reporte>>(
              stream: service.obtenerReportes(),
              builder: (context, snapshot) {
                final reportes = (snapshot.data ?? const <Reporte>[])
                    .where((r) => r.latitud != 0 || r.longitud != 0)
                    .toList();

                final centro = reportes.isNotEmpty
                    ? LatLng(reportes.first.latitud, reportes.first.longitud)
                    : _puntoPorDefecto;

                return IgnorePointer(
                  child: FlutterMap(
                    key: ValueKey(centro),
                    options: MapOptions(
                      initialCenter: centro,
                      initialZoom: 13,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.reportes.ciudadanos',
                      ),
                      MarkerLayer(
                        markers: reportes
                            .map(
                              (r) => Marker(
                                point: LatLng(r.latitud, r.longitud),
                                width: 34,
                                height: 34,
                                alignment: Alignment.topCenter,
                                child: const Icon(
                                  Icons.location_pin,
                                  color: _accent,
                                  size: 34,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                );
              },
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black54, Colors.transparent],
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Mapa de reportes',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Abrir mapa',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.open_in_full,
                              color: Colors.white,
                              size: 16,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
