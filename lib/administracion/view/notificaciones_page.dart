import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../reportes/models/notificacion_model.dart';
import '../repository/notificaciones_repository.dart';
import '../repository/reportes_repository.dart';
import 'reporte_detalle_page.dart';

const _accent = Color(0xFF087F8C);

class NotificacionesPage extends StatefulWidget {
  const NotificacionesPage({super.key});

  @override
  State<NotificacionesPage> createState() => _NotificacionesPageState();
}

class _NotificacionesPageState extends State<NotificacionesPage> {
  final NotificacionesRepository _notificacionesRepo =
      NotificacionesRepository();
  final ReportesRepository _reportesRepo = ReportesRepository();

  Future<void> _abrirNotificacion(Notificacion notificacion) async {
    if (!notificacion.leida) {
      await _notificacionesRepo.marcarComoLeida(notificacion.id);
    }

    if (notificacion.reporteId.isEmpty) return;

    final reporte = await _reportesRepo.obtenerReportePorId(
      notificacion.reporteId,
    );

    if (!mounted) return;

    if (reporte == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este reporte ya no está disponible.')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReporteDetallePage(
          reporteInicial: reporte,
          repository: _reportesRepo,
        ),
      ),
    );
  }

  IconData _iconoPorTipo(String tipo) {
    switch (tipo) {
      case 'nuevo_comentario':
        return Icons.forum_outlined;
      case 'cambio_estatus':
        return Icons.sync_alt;
      case 'nuevo_apoyo':
        return Icons.thumb_up_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

    if (user == null || user.isAnonymous) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          title: const Text('Notificaciones'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Inicia sesión con una cuenta registrada para recibir avisos sobre tus reportes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ),
        ),
      );
    }

    return StreamBuilder<List<Notificacion>>(
      stream: _notificacionesRepo.observarNotificaciones(user.uid),
      builder: (context, snapshot) {
        final notificaciones = snapshot.data ?? const <Notificacion>[];
        final tieneNoLeidas = notificaciones.any((n) => !n.leida);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
            title: const Text('Notificaciones'),
            actions: [
              if (tieneNoLeidas)
                IconButton(
                  tooltip: 'Marcar todas como leídas',
                  onPressed: () =>
                      _notificacionesRepo.marcarTodasComoLeidas(user.uid),
                  icon: const Icon(Icons.done_all),
                ),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  notificaciones.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Center(
                  child: Text('No se pudieron cargar tus notificaciones.'),
                );
              }

              if (notificaciones.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 56,
                          color: Colors.black38,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No tienes notificaciones por ahora.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: notificaciones.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final notif = notificaciones[index];

                  return Dismissible(
                    key: ValueKey(notif.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: Colors.red.shade400,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.delete_outline, color: Colors.white),
                    ),
                    onDismissed: (_) =>
                        _notificacionesRepo.eliminarNotificacion(notif.id),
                    child: Card(
                      elevation: 0,
                      color: notif.leida
                          ? Colors.white
                          : const Color(0xFFF0F8F9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: notif.leida
                              ? const Color(0xFFE5ECEC)
                              : _accent.withValues(alpha: 0.35),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _abrirNotificacion(notif),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: const Color(0xFFE1EFF0),
                                foregroundColor: _accent,
                                child: Icon(_iconoPorTipo(notif.tipo)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            notif.titulo,
                                            style: TextStyle(
                                              fontWeight: notif.leida
                                                  ? FontWeight.w600
                                                  : FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        if (!notif.leida)
                                          Container(
                                            width: 9,
                                            height: 9,
                                            decoration: const BoxDecoration(
                                              color: _accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      notif.mensaje,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      notif.fechaCreacion != null
                                          ? formatoFecha.format(
                                              notif.fechaCreacion!,
                                            )
                                          : 'Reciente',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}