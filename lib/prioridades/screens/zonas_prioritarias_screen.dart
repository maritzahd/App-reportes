import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../administracion/repository/reportes_repository.dart';
import '../../administracion/view/reporte_detalle_page.dart';
import '../../reportes/models/reporte_model.dart';
import '../../reportes/services/reporte_service.dart';
import '../services/calculo_prioridad.dart';
import '../widgets/capa_zonas.dart';
import '../widgets/chip_prioridad.dart';
import '../widgets/filtro_prioridad.dart';

class ZonasPrioritariasScreen extends StatefulWidget {
  const ZonasPrioritariasScreen({super.key});

  @override
  State<ZonasPrioritariasScreen> createState() =>
      _ZonasPrioritariasScreenState();
}

class _ZonasPrioritariasScreenState extends State<ZonasPrioritariasScreen> {
  final _reportes = ReporteService().obtenerReportes();
  final _repositorio = ReportesRepository();
  Prioridad? _filtro;

  void _abrir(Reporte reporte) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReporteDetallePage(
          reporteInicial: reporte,
          repository: _repositorio,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zonas prioritarias')),
      body: StreamBuilder<List<Reporte>>(
        stream: _reportes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final visibles = priorizar(snapshot.data!)
              .where((r) => _filtro == null || r.nivel == _filtro)
              .toList();
          final zonas = agrupar(visibles);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: FiltroPrioridad(
                  seleccionada: _filtro,
                  onChanged: (p) => setState(() => _filtro = p),
                ),
              ),
              if (visibles.isEmpty)
                const Expanded(
                  child: Center(child: Text('No hay reportes activos.')),
                )
              else ...[
                Expanded(
                  child: FlutterMap(
                    // Vuelve a centrar al cambiar el filtro.
                    key: ValueKey(_filtro),
                    options: MapOptions(
                      initialCenter:
                          LatLng(zonas.first.latitud, zonas.first.longitud),
                      initialZoom: 14,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.reportes.ciudadanos',
                      ),
                      CapaZonas(zonas: zonas),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final r in visibles)
                        ListTile(
                          title: Text(r.reporte.titulo),
                          subtitle: Text(
                            '${r.reporte.categoria} · '
                            '${r.reporte.totalApoyos} apoyos',
                          ),
                          trailing: ChipPrioridad(prioridad: r.nivel),
                          onTap: () => _abrir(r.reporte),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
