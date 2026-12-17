import 'package:flutter/material.dart';

/// Advertencia cuando una fotografía no se puede usar.
class AvisoImagen extends StatelessWidget {
  const AvisoImagen({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.block, color: Colors.red),
      title: const Text('Fotografía no permitida'),
      content: const Text(
        'La imagen parece tener contenido sexual o inapropiado y no se agregó '
        'al reporte. Elige otra fotografía.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Entendido'),
        ),
      ],
    );
  }
}
