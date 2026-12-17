import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/ubicacion_service.dart';

const _accent = Color(0xFF087F8C);
const _puntoPorDefecto = LatLng(19.4326, -99.1332);

class MapaSelectorScreen extends StatefulWidget {
  final double? latitudInicial;
  final double? longitudInicial;

  const MapaSelectorScreen({
    super.key,
    this.latitudInicial,
    this.longitudInicial,
  });

  @override
  State<MapaSelectorScreen> createState() => _MapaSelectorScreenState();
}

class _MapaSelectorScreenState extends State<MapaSelectorScreen> {
  final MapController _mapController = MapController();
  final UbicacionService _ubicacionService = UbicacionService();

  late LatLng _puntoSeleccionado;
  String _direccion = 'Toca el mapa para elegir una ubicación';
  bool _cargandoDireccion = false;

  @override
  void initState() {
    super.initState();
    _puntoSeleccionado =
        widget.latitudInicial != null && widget.longitudInicial != null
            ? LatLng(widget.latitudInicial!, widget.longitudInicial!)
            : _puntoPorDefecto;

    _actualizarDireccion(_puntoSeleccionado);
  }

  Future<void> _actualizarDireccion(LatLng punto) async {
    setState(() {
      _puntoSeleccionado = punto;
      _cargandoDireccion = true;
    });

    final direccion = await _ubicacionService.obtenerDireccion(
      punto.latitude,
      punto.longitude,
    );

    if (!mounted) return;
    setState(() {
      _direccion = direccion;
      _cargandoDireccion = false;
    });
  }

  Future<void> _irAMiUbicacion() async {
    setState(() => _cargandoDireccion = true);
    try {
      final actual = await _ubicacionService.obtenerUbicacionActual();
      if (!mounted) return;

      final punto = LatLng(actual.latitud, actual.longitud);
      _mapController.move(punto, 16);
      setState(() {
        _puntoSeleccionado = punto;
        _direccion = actual.direccion;
        _cargandoDireccion = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargandoDireccion = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _confirmar() {
    Navigator.of(context).pop(
      UbicacionObtenida(
        latitud: _puntoSeleccionado.latitude,
        longitud: _puntoSeleccionado.longitude,
        direccion: _direccion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Seleccionar ubicación'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _puntoSeleccionado,
              initialZoom: 16,
              onTap: (_, punto) => _actualizarDireccion(punto),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.reportes.ciudadanos',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _puntoSeleccionado,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_pin,
                      color: _accent,
                      size: 44,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 16,
            right: 16,
            child: FloatingActionButton.small(
              heroTag: 'btn_mi_ubicacion',
              backgroundColor: Colors.white,
              foregroundColor: _accent,
              tooltip: 'Ir a mi ubicación',
              onPressed: _cargandoDireccion ? null : _irAMiUbicacion,
              child: const Icon(Icons.my_location),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: _accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _cargandoDireccion
                        ? const Text('Obteniendo dirección...')
                        : Text(
                            _direccion,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _cargandoDireccion ? null : _confirmar,
                icon: const Icon(Icons.check),
                label: const Text('Confirmar ubicación'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
