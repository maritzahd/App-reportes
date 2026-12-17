import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/imagen_service.dart';

const _accent = Color(0xFF087F8C);

class SelectorImagenes extends StatefulWidget {
  final List<File> imagenes;
  final ValueChanged<File> onAgregar;
  final ValueChanged<int> onEliminar;
  final bool habilitado;

  const SelectorImagenes({
    super.key,
    required this.imagenes,
    required this.onAgregar,
    required this.onEliminar,
    this.habilitado = true,
  });

  @override
  State<SelectorImagenes> createState() => _SelectorImagenesState();
}

class _SelectorImagenesState extends State<SelectorImagenes> {
  final ImagenService _imagenService = ImagenService();

  Future<void> _seleccionar(ImageSource origen) async {
    try {
      final archivo = await _imagenService.seleccionarImagen(origen);
      if (archivo != null && mounted) {
        widget.onAgregar(archivo);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo obtener la fotografía: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.photo_camera_outlined, color: _accent),
                SizedBox(width: 8),
                Text(
                  'Fotografías',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.habilitado
                        ? () => _seleccionar(ImageSource.camera)
                        : null,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Cámara'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.habilitado
                        ? () => _seleccionar(ImageSource.gallery)
                        : null,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Galería'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.imagenes.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE1EFF0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Agrega al menos una fotografía del problema.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              )
            else
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.imagenes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            widget.imagenes[index],
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        if (widget.habilitado)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: InkWell(
                              onTap: () => widget.onEliminar(index),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
