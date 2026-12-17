import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseAlmacenService {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  final String bucket = 'img';

  Future<String> subirImagen({
    required File imagen,
    required String usuarioId,
    String? nombre,
  }) async {
    try {
      // Generar nombre único
      final String extension =
          imagen.path.split('.').last.toLowerCase();

      final String nombreArchivo =
          '${nombre ?? const Uuid().v4()}.$extension';

      // Organizar por usuario
      final String ruta =
          '$usuarioId/$nombreArchivo';

      // Subir fotografía
      try {
        await _supabase.storage
            .from(bucket)
            .upload(
              ruta,
              imagen,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );
      } on StorageException catch (e) {
        // En un reintento la foto puede haber subido ya.
        final repetida = e.statusCode == '409' || e.error == 'Duplicate';
        if (nombre == null || !repetida) rethrow;
      }

      // Obtener URL pública usando la ruta relativa al bucket
      final String url = _supabase.storage
          .from(bucket)
          .getPublicUrl(ruta);

      return url;

    } catch (e) {
      throw Exception(
        'Error al subir la fotografía: $e',
      );
    }
  }
}
