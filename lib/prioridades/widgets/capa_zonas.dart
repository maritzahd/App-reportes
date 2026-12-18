import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/calculo_prioridad.dart';

/// Capa para [FlutterMap]: un círculo por zona con su número de reportes.
class CapaZonas extends StatelessWidget {
  const CapaZonas({required this.zonas, super.key});

  final List<Zona> zonas;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleLayer(
          circles: [
            for (final z in zonas)
              CircleMarker(
                point: LatLng(z.latitud, z.longitud),
                radius: 160,
                useRadiusInMeter: true,
                color: z.nivel.color.withValues(alpha: 0.3),
                borderColor: z.nivel.color,
                borderStrokeWidth: 2,
              ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final z in zonas)
              Marker(
                point: LatLng(z.latitud, z.longitud),
                width: 30,
                height: 30,
                child: CircleAvatar(
                  backgroundColor: z.nivel.color,
                  foregroundColor: Colors.white,
                  child: Text(
                    '${z.reportes.length}',
                    semanticsLabel: 'Zona de prioridad ${z.nivel.etiqueta}, '
                        '${z.reportes.length} reportes',
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
