import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:nsfw_detector_flutter/nsfw_detector_flutter.dart';

/// Ordenados de menor a mayor gravedad.
enum Veredicto { aprobada, revision, bloqueada }

class ImagenBloqueada implements Exception {
  const ImagenBloqueada();

  @override
  String toString() => 'Una fotografía tiene contenido no permitido';
}

/// Sin puntaje (no se pudo analizar) la imagen pasa a revisión.
Veredicto veredictoPorPuntaje(double? puntaje) {
  if (puntaje == null) return Veredicto.revision;
  if (puntaje >= 0.7) return Veredicto.bloqueada;
  if (puntaje >= 0.4) return Veredicto.revision;
  return Veredicto.aprobada;
}

/// Clasifica fotografías en el dispositivo (modelo Yahoo open_nsfw).
class Moderador {
  Moderador({Future<double?> Function(File foto)? puntaje})
      : _puntaje = puntaje ?? _conModelo;

  final Future<double?> Function(File foto) _puntaje;

  Future<Veredicto> analizar(File foto) async {
    try {
      return veredictoPorPuntaje(await _puntaje(foto));
    } catch (e) {
      debugPrint('Moderación: $e');
      return Veredicto.revision;
    }
  }

  /// Devuelve el veredicto más grave del conjunto.
  Future<Veredicto> analizarTodas(List<File> fotos) async {
    var peor = Veredicto.aprobada;
    for (final foto in fotos) {
      final veredicto = await analizar(foto);
      if (veredicto.index > peor.index) peor = veredicto;
    }
    return peor;
  }

  static Future<double?> _conModelo(File foto) async {
    if (!Platform.isAndroid && !Platform.isIOS) return null;

    final resultado = await NsfwDetector.detectBytesInBackground(
      await foto.readAsBytes(),
    );
    return resultado?.score;
  }
}
