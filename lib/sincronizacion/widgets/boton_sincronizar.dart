import 'package:flutter/material.dart';

class BotonSincronizar extends StatelessWidget {
  const BotonSincronizar({
    required this.ocupado,
    required this.onPressed,
    super.key,
  });

  final bool ocupado;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: ocupado ? null : onPressed,
      icon: ocupado
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.sync),
      label: Text(ocupado ? 'Sincronizando...' : 'Sincronizar ahora'),
    );
  }
}
