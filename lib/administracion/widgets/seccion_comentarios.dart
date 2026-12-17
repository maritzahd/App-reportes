import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../reportes/models/comentario_model.dart';
import '../../../usuarios/usuario_servicio.dart';
import '../repository/comentarios_repository.dart';

const _accent = Color(0xFF087F8C);

class SeccionComentarios extends StatefulWidget {
  const SeccionComentarios({
    super.key,
    required this.reporteId,
  });

  final String reporteId;

  @override
  State<SeccionComentarios> createState() => _SeccionComentariosState();
}

class _SeccionComentariosState extends State<SeccionComentarios> {
  final ComentariosRepository _repository = ComentariosRepository();
  final UsuarioServicio _usuarioServicio = UsuarioServicio();
  final TextEditingController _controller = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _enviarComentario() async {
    final texto = _controller.text.trim();
    if (texto.isEmpty) return;

    setState(() => _enviando = true);
    try {
      await _repository.agregarComentario(
        reporteId: widget.reporteId,
        texto: texto,
      );
      _controller.clear();
      if (mounted) FocusScope.of(context).unfocus();
    } on ComentariosException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mensaje)),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _dialogoEditar(Comentario comentario) async {
    final editController = TextEditingController(text: comentario.texto);

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar comentario'),
        content: TextField(
          controller: editController,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Escribe tu comentario...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (confirmado == true && mounted) {
      try {
        await _repository.editarComentario(
          comentarioId: comentario.id,
          nuevoTexto: editController.text,
        );
      } on ComentariosException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.mensaje)),
        );
      }
    }

    editController.dispose();
  }

  Future<void> _confirmarEliminar(Comentario comentario) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar comentario'),
        content: const Text(
          '¿Seguro que deseas eliminar este comentario? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmado == true && mounted) {
      try {
        await _repository.eliminarComentario(comentario.id);
      } on ComentariosException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.mensaje)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final uidActual = user?.uid;
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    return StreamBuilder<String>(
      stream: uidActual != null
          ? _usuarioServicio.escucharRol(uidActual)
          : Stream.value('invitado'),
      initialData: (user != null && !user.isAnonymous) ? 'usuario' : 'invitado',
      builder: (context, rolSnapshot) {
        final permisos = Permisos(rolSnapshot.data ?? 'invitado');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 36),
            StreamBuilder<List<Comentario>>(
              stream: _repository.observarComentarios(widget.reporteId),
              builder: (context, snapshot) {
                final comentarios = snapshot.data ?? const <Comentario>[];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.forum_outlined, color: _accent),
                        const SizedBox(width: 8),
                        Text(
                          'Comentarios (${comentarios.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (permisos.puedeComentar)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              minLines: 1,
                              maxLines: 3,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                hintText: 'Escribe un comentario...',
                                filled: true,
                                fillColor: const Color(0xFFF3F6F6),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              padding: const EdgeInsets.all(14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _enviando ? null : _enviarComentario,
                            child: _enviando
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 20),
                          ),
                        ],
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE1EFF0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Inicia sesión con una cuenta registrada para participar en los comentarios.',
                          style: TextStyle(fontSize: 13, color: _accent),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        comentarios.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (snapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No se pudieron cargar los comentarios.',
                          style: TextStyle(color: Colors.red),
                        ),
                      )
                    else if (comentarios.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Aún no hay comentarios. Sé el primero en comentar.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: comentarios.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final c = comentarios[index];
                          final esAutor =
                              uidActual != null && c.uidUsuario == uidActual;
                          final puedeEditar = esAutor;
                          final puedeEliminar =
                              esAutor || permisos.esAdministrador;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE5ECEC),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: const Color(0xFFE1EFF0),
                                      child: Text(
                                        c.usuarioNombre.isNotEmpty
                                            ? c.usuarioNombre[0].toUpperCase()
                                            : 'C',
                                        style: const TextStyle(
                                          color: _accent,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 6,
                                        children: [
                                          Text(
                                            c.usuarioNombre,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (c.rolUsuario == 'administrador')
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE1EFF0),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                'Admin',
                                                style: TextStyle(
                                                  color: _accent,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (puedeEditar || puedeEliminar)
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        iconSize: 18,
                                        onSelected: (opcion) {
                                          if (opcion == 'editar') {
                                            _dialogoEditar(c);
                                          } else if (opcion == 'eliminar') {
                                            _confirmarEliminar(c);
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          if (puedeEditar)
                                            const PopupMenuItem(
                                              value: 'editar',
                                              child: Text('Editar'),
                                            ),
                                          if (puedeEliminar)
                                            const PopupMenuItem(
                                              value: 'eliminar',
                                              child: Text(
                                                'Eliminar',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  c.texto,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${c.fechaCreacion != null ? formatoFecha.format(c.fechaCreacion!) : 'Enviando...'}${c.editado ? ' · editado' : ''}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black45,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}