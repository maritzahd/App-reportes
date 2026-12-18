import 'package:flutter/material.dart';

import '../services/calculo_prioridad.dart';

class ChipPrioridad extends StatelessWidget {
  const ChipPrioridad({required this.prioridad, super.key});

  final Prioridad prioridad;

  @override
  Widget build(BuildContext context) {
    return Chip(
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
      backgroundColor: prioridad.color,
      label: Text(
        prioridad.etiqueta,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
