import 'package:flutter/material.dart';

import '../services/calculo_prioridad.dart';

/// `null` significa todas las prioridades.
class FiltroPrioridad extends StatelessWidget {
  const FiltroPrioridad({
    required this.seleccionada,
    required this.onChanged,
    super.key,
  });

  final Prioridad? seleccionada;
  final ValueChanged<Prioridad?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final p in <Prioridad?>[null, ...Prioridad.values])
          ChoiceChip(
            label: Text(p?.etiqueta ?? 'Todas'),
            selected: p == seleccionada,
            onSelected: (_) => onChanged(p),
          ),
      ],
    );
  }
}
