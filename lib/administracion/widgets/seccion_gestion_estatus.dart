import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../reportes/models/estatus_reporte.dart';
import '../../../reportes/models/historial_estatus_model.dart';
import '../../../reportes/models/reporte_model.dart';
import '../../../usuarios/usuario_servicio.dart';
import '../repository/reportes_repository.dart';

const _accent = Color(0xFF087F8C);

class SeccionGestionEstatus extends StatelessWidget {
  const SeccionGestionEstatus({
    super.key,
    required this.reporte,
    required this.repository,
  });

  final Reporte reporte;
  final ReportesRepository repository;

  void _abrirModalCambioEstatus(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ModalCambioEstatus(
        reporte: reporte,
        repository: repository,
      ),
    );
  }

  Future<void> _confirmarEliminarReporte(BuildContext context) async {
  final confirmado = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Eliminar reporte'),
      content: Text(
        '¿Seguro que deseas eliminar permanentemente "${reporte.titulo}"? Esta acción no se puede deshacer.',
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

  if (confirmado != true || !context.mounted) return;

  try {
    await repository.eliminarReporte(reporte.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reporte eliminado correctamente.')),
    );
    Navigator.of(context).pop(); // Regresa al listado de reportes.
  } on ReportesException catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.mensaje)),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    final uidActual = FirebaseAuth.instance.currentUser?.uid;
    final usuarioServicio = UsuarioServicio();
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    return StreamBuilder<String>(
      stream: uidActual != null
          ? usuarioServicio.escucharRol(uidActual)
          : Stream.value('invitado'),
      initialData: 'invitado',
      builder: (context, rolSnapshot) {
        final permisos = Permisos(rolSnapshot.data ?? 'invitado');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (permisos.puedeAdministrarEstatus) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE1EFF0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings_outlined,
                          color: _accent,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Panel de administración',
                          style: TextStyle(
                            color: _accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _accent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _abrirModalCambioEstatus(context),
                        icon: const Icon(Icons.sync_alt),
                        label: const Text('Cambiar estatus del reporte'),
                      ),
                    ),
                    if (permisos.puedeEliminarReportes) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _confirmarEliminarReporte(context),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Eliminar reporte'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const Divider(height: 36),
            StreamBuilder<List<HistorialEstatus>>(
              stream: repository.observarHistorialEstatus(reporte.id),
              builder: (context, snapshot) {
                final historial = snapshot.data ?? const <HistorialEstatus>[];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.history, color: _accent),
                        const SizedBox(width: 8),
                        Text(
                          'Historial de seguimiento (${historial.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        historial.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (historial.isEmpty)
                      const Text(
                        'Aún no se han registrado cambios de estatus en este reporte.',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: historial.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = historial[index];
                          final estNuevo = EstatusReporte.desdeTexto(
                            item.estatusNuevo,
                          );
                          final estAnterior = EstatusReporte.desdeTexto(
                            item.estatusAnterior,
                          );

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
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      estAnterior.etiqueta,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward,
                                      size: 14,
                                      color: Colors.black45,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: estNuevo.color.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        estNuevo.etiqueta,
                                        style: TextStyle(
                                          color: estNuevo.color,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (item.comentario.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    item.comentario,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                                if (item.evidenciaUrl != null &&
                                    item.evidenciaUrl!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      item.evidenciaUrl!,
                                      height: 130,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  'Por ${item.adminNombre} · ${item.fecha != null ? formatoFecha.format(item.fecha!) : 'Guardando...'}',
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

class _ModalCambioEstatus extends StatefulWidget {
  const _ModalCambioEstatus({
    required this.reporte,
    required this.repository,
  });

  final Reporte reporte;
  final ReportesRepository repository;

  @override
  State<_ModalCambioEstatus> createState() => _ModalCambioEstatusState();
}

class _ModalCambioEstatusState extends State<_ModalCambioEstatus> {
  final TextEditingController _notaController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  late EstatusReporte _estatusSeleccionado;
  File? _imagenEvidencia;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _estatusSeleccionado = EstatusReporte.desdeTexto(widget.reporte.estatus);
  }

  @override
  void dispose() {
    _notaController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarImagen(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1280,
      );
      if (picked != null && mounted) {
        setState(() => _imagenEvidencia = File(picked.path));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo seleccionar la imagen.')),
      );
    }
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      await widget.repository.actualizarEstatusReporte(
        reporte: widget.reporte,
        nuevoEstatus: _estatusSeleccionado,
        nota: _notaController.text,
        imagenEvidencia: _estatusSeleccionado == EstatusReporte.resuelto
            ? _imagenEvidencia
            : null,
      );

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Estatus actualizado a "${_estatusSeleccionado.etiqueta}".',
          ),
        ),
      );
    } on ReportesException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mensaje)),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esRechazado = _estatusSeleccionado == EstatusReporte.rechazado;
    final esResuelto = _estatusSeleccionado == EstatusReporte.resuelto;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Actualizar estatus del reporte',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final est in EstatusReporte.values)
                    ChoiceChip(
                      label: Text(est.etiqueta),
                      selected: _estatusSeleccionado == est,
                      selectedColor: est.color.withValues(alpha: 0.2),
                      onSelected: _guardando
                          ? null
                          : (_) => setState(() => _estatusSeleccionado = est),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notaController,
                enabled: !_guardando,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: esRechazado
                      ? 'Motivo de rechazo (obligatorio)'
                      : 'Nota o seguimiento (opcional)',
                  hintText: esRechazado
                      ? 'Explica por qué se rechaza este reporte...'
                      : 'Ej. Cuadrilla asignada para reparación...',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (esResuelto) ...[
                const SizedBox(height: 16),
                const Text(
                  'Foto de evidencia de resolución (opcional)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                if (_imagenEvidencia != null) ...[
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          _imagenEvidencia!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                        ),
                        onPressed: _guardando
                            ? null
                            : () => setState(() => _imagenEvidencia = null),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _guardando
                            ? null
                            : () => _seleccionarImagen(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Cámara'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _guardando
                            ? null
                            : () => _seleccionarImagen(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galería'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar cambio de estatus'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}