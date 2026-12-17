import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class UbicacionObtenida {
  final double latitud;
  final double longitud;
  final String direccion;

  const UbicacionObtenida({
    required this.latitud,
    required this.longitud,
    required this.direccion,
  });
}

class UbicacionService {
  UbicacionService({Geocoding? geocoding})
      : _geocoding = geocoding ?? Geocoding();

  final Geocoding _geocoding;

  /// Obtiene la posición actual por GPS y la convierte a dirección legible.
  Future<UbicacionObtenida> obtenerUbicacionActual({
    Duration espera = const Duration(seconds: 15),
  }) async {
    final servicioActivo = await Geolocator.isLocationServiceEnabled();
    if (!servicioActivo) {
      throw Exception('Activa el GPS del dispositivo para continuar');
    }

    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }

    if (permiso == LocationPermission.denied) {
      throw Exception('Se requiere permiso de ubicación para usar el GPS');
    }

    if (permiso == LocationPermission.deniedForever) {
      throw Exception(
        'El permiso de ubicación fue denegado permanentemente. Habilítalo en ajustes.',
      );
    }

    final posicion = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: espera,
      ),
    );

    final direccion = await obtenerDireccion(
      posicion.latitude,
      posicion.longitude,
    );

    return UbicacionObtenida(
      latitud: posicion.latitude,
      longitud: posicion.longitude,
      direccion: direccion,
    );
  }

  /// Última posición que el celular recuerda y cuándo se tomó, si existe.
  Future<(UbicacionObtenida, DateTime)?> obtenerUltimaConocida() async {
    try {
      final posicion = await Geolocator.getLastKnownPosition();
      if (posicion == null) return null;

      final ubicacion = UbicacionObtenida(
        latitud: posicion.latitude,
        longitud: posicion.longitude,
        direccion: await obtenerDireccion(
          posicion.latitude,
          posicion.longitude,
        ),
      );
      return (ubicacion, posicion.timestamp.toLocal());
    } catch (_) {
      // Sin permiso o en una plataforma que no la ofrece.
      return null;
    }
  }

  /// Convierte coordenadas en una dirección legible; si falla, devuelve las coordenadas.
  Future<String> obtenerDireccion(double latitud, double longitud) async {
    try {
      final lugares = await _geocoding
          .placemarkFromCoordinates(latitud, longitud)
          .timeout(const Duration(seconds: 10));

      if (lugares.isEmpty) {
        return _formatearCoordenadas(latitud, longitud);
      }

      final lugar = lugares.first;
      final partes = <String>[
        if ((lugar.street ?? '').trim().isNotEmpty) lugar.street!.trim(),
        if ((lugar.subLocality ?? '').trim().isNotEmpty)
          lugar.subLocality!.trim(),
        if ((lugar.locality ?? '').trim().isNotEmpty) lugar.locality!.trim(),
        if ((lugar.administrativeArea ?? '').trim().isNotEmpty)
          lugar.administrativeArea!.trim(),
      ];

      if (partes.isEmpty) {
        return _formatearCoordenadas(latitud, longitud);
      }

      return partes.join(', ');
    } catch (_) {
      return _formatearCoordenadas(latitud, longitud);
    }
  }

  String _formatearCoordenadas(double latitud, double longitud) {
    return '${latitud.toStringAsFixed(5)}, ${longitud.toStringAsFixed(5)}';
  }
}
