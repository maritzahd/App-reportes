import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../base_datos_local/models/reporte_pendiente.dart';

class TarjetaPendiente extends StatelessWidget {
  const TarjetaPendiente({
    required this.reporte,
    required this.onEnviarIgual,
    required this.onDescartar,
    super.key,
  });

  final ReportePendiente reporte;
  final VoidCallback onEnviarIgual;
  final VoidCallback onDescartar;

  @override
  Widget build(BuildContext context) {
    final aviso = reporte.duplicado
        ? 'Hay reportes activos a menos de 50 m. ¿Quieres enviarlo?'
        : reporte.error == null
            ? null
            : 'No se pudo enviar: ${reporte.error}';

    return Card(
      color: Colors.white,
      elevation: 0,
      child: Column(
        children: [
          ListTile(
            leading: reporte.fotos.isEmpty
                ? const Icon(Icons.image_not_supported_outlined)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(reporte.fotos.first),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                  ),
            title: Text(reporte.titulo),
            subtitle: Text(
              '${DateFormat('dd/MM/yyyy HH:mm').format(reporte.fecha)}\n'
              '${reporte.direccion}',
            ),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: 'Descartar',
              onPressed: onDescartar,
              icon: const Icon(Icons.delete_outline),
            ),
          ),
          if (aviso != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                aviso,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (reporte.duplicado)
            TextButton(
              onPressed: onEnviarIgual,
              child: const Text('Enviar igual'),
            ),
        ],
      ),
    );
  }
}
