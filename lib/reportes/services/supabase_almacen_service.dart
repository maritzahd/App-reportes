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
  }) async {
    try {
      // Generar nombre único
      final String extension =
          imagen.path.split('.').last.toLowerCase();

      final String nombreArchivo =
          '${const Uuid().v4()}.$extension';

      // Organizar por usuario
      final String ruta =
          '$usuarioId/$nombreArchivo';

      // Subir fotografía
      final response = await _supabase.storage
          .from(bucket)
          .upload(
            ruta,
            imagen,
            fileOptions: const FileOptions(
              cacheControl: '3600',
              upsert: false,
            ),
          );

      // Obtener URL pública
      final String url = _supabase.storage
          .from(bucket)
          .getPublicUrl(response);

      return url;

    } catch (e) {
      throw Exception(
        'Error al subir la fotografía: $e',
      );
    }
  }
}
