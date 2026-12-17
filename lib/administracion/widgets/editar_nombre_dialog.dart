import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../usuarios/usuario_servicio.dart';

const _accent = Color(0xFF087F8C);

/// Abre el diálogo para que un usuario registrado edite su nombre o alias.
Future<bool> mostrarDialogoEditarNombre(BuildContext context) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || user.isAnonymous) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Inicia sesión con una cuenta registrada para editar tu alias.',
        ),
      ),
    );
    return false;
  }

  final usuarioServicio = UsuarioServicio();
  String nombreActual = user.displayName?.trim() ?? '';

  try {
    final nombreDb = await usuarioServicio.obtenerNombre(user.uid);
    if (nombreDb.isNotEmpty) nombreActual = nombreDb;
  } catch (_) {
    // Si falla la lectura previa, abre con displayName.
  }

  if (!context.mounted) return false;

  final resultado = await showDialog<bool>(
    context: context,
    builder: (_) => _EditarNombreDialog(
      uid: user.uid,
      nombreInicial: nombreActual,
      usuarioServicio: usuarioServicio,
    ),
  );

  return resultado == true;
}

class _EditarNombreDialog extends StatefulWidget {
  const _EditarNombreDialog({
    required this.uid,
    required this.nombreInicial,
    required this.usuarioServicio,
  });

  final String uid;
  final String nombreInicial;
  final UsuarioServicio usuarioServicio;

  @override
  State<_EditarNombreDialog> createState() => _EditarNombreDialogState();
}

class _EditarNombreDialogState extends State<_EditarNombreDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.nombreInicial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final nuevoNombre = _controller.text.trim();
    setState(() => _guardando = true);

    try {
      await widget.usuarioServicio.actualizarNombre(widget.uid, nuevoNombre);

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tu alias ahora es "$nuevoNombre".')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final mensaje = e.code == 'permission-denied'
          ? 'No tienes permisos para modificar el nombre.'
          : 'No se pudo actualizar tu alias. Intenta nuevamente.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ocurrió un error inesperado al guardar tu alias.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar nombre o alias'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nombre o alias público',
            hintText: 'Ej. María G. o Vecino Centro',
            border: OutlineInputBorder(),
          ),
          validator: (valor) {
            final texto = (valor ?? '').trim();
            if (texto.isEmpty) return 'Ingresa un nombre o alias.';
            if (texto.length < 2) return 'Debe tener al menos 2 caracteres.';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _accent),
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}