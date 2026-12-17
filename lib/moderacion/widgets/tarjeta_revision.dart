import 'package:flutter/material.dart';

import '../../reportes/models/reporte_model.dart';

class TarjetaRevision extends StatelessWidget {
  const TarjetaRevision({
    required this.reporte,
    required this.onAprobar,
    required this.onRechazar,
    super.key,
  });

  final Reporte reporte;
  final VoidCallback onAprobar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(reporte.titulo),
            subtitle: Text(reporte.descripcion),
          ),
          SizedBox(
            height: 180,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final url in reporte.fotosUrls)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Image.network(
                      url,
                      width: 180,
                      fit: BoxFit.cover,
                      semanticLabel: 'Fotografía en revisión',
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined, size: 48),
                    ),
                  ),
              ],
            ),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onRechazar,
                child: const Text('Mantener oculta'),
              ),
              FilledButton(
                onPressed: onAprobar,
                child: const Text('Aprobar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
