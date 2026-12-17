import 'package:flutter/material.dart';

const _accent = Color(0xFF087F8C);

class TarjetaUbicacion extends StatelessWidget {
  const TarjetaUbicacion({
    required this.direccion,
    required this.buscando,
    required this.habilitado,
    required this.hayInternet,
    required this.onUsarActual,
    required this.onAbrirMapa,
    super.key,
  });

  /// `null` mientras no se haya elegido una ubicación.
  final String? direccion;
  final bool buscando;
  final bool habilitado;
  final bool hayInternet;
  final VoidCallback onUsarActual;
  final VoidCallback onAbrirMapa;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.location_on_outlined, color: _accent),
                SizedBox(width: 8),
                Text(
                  'Ubicación',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE1EFF0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                buscando
                    ? 'Obteniendo tu ubicación...'
                    : direccion ?? 'Aún no se ha seleccionado una ubicación.',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: habilitado && !buscando ? onUsarActual : null,
              icon: const Icon(Icons.my_location),
              label: const Text('Usar ubicación actual'),
            ),
            OutlinedButton.icon(
              onPressed: habilitado && hayInternet ? onAbrirMapa : null,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Seleccionar en el mapa'),
            ),
            if (!hayInternet)
              const Text(
                'El mapa necesita internet.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
          ],
        ),
      ),
    );
  }
}
