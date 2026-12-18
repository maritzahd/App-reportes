import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../authentication/repository/authentication_repository.dart';
import '../moderacion/screens/revision_imagenes_screen.dart';
import '../prioridades/screens/zonas_prioritarias_screen.dart';
import '../reportes/screens/categorias_screen.dart';
import '../reportes/screens/mapa_reportes_screen.dart';
import '../reportes/screens/reporte_screen.dart';
import '../reportes/screens/reportes_cercanos_screen.dart';
import '../sincronizacion/screens/pendientes_screen.dart';
import '../sincronizacion/widgets/banner_conexion.dart';
import '../usuarios/usuario_servicio.dart';

import '../administracion/view/reportes_page.dart';
import '../administracion/widgets/editar_nombre_dialog.dart';
import '../administracion/repository/notificaciones_repository.dart';
import '../administracion/view/notificaciones_page.dart';
import '../administracion/view/catalogo_estatus_page.dart';
import '../administracion/view/estadisticas_page.dart';

const _accent = Color(0xFF087F8C);

const _sections = <(String, IconData, String)>[
  ('Nuevo reporte', Icons.add_a_photo_outlined, 'Fotografía y descripción'),
  //('Ubicación', Icons.map_outlined, 'Ubicación de los reportes'),
  ('Categorías', Icons.category_outlined, 'Clasificación de reportes'),
  //('Reportes cercanos', Icons.radar, 'Cercanía y duplicados'),
  ('Estatus', Icons.assignment_turned_in_outlined, 'Seguimiento de reportes'),
  //('Comentarios', Icons.forum_outlined, 'Conversaciones en tiempo real'),
  ('Sin internet', Icons.cloud_off_outlined, 'Reportes y sincronización'),
  //('Notificaciones', Icons.notifications_none, 'Avisos y novedades'),
  ('Reportes', Icons.list_alt, 'Consulta de reportes'),
  ('Estadísticas', Icons.bar_chart_outlined, 'Resumen y métricas de reportes'),
  ('Desafíos', Icons.emoji_events_outlined, 'Metas y participación'),
  ('Zonas prioritarias', Icons.priority_high, 'Problemas más urgentes'),
  ('Revisión de imágenes', Icons.image_search, 'Fotografías marcadas'),
];

class HomePage extends StatefulWidget {
  final String rol;

  const HomePage({super.key, required this.rol});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool busy = false;

  Permisos get permisos => Permisos(widget.rol);

  bool puedeAbrir(String apartado) {
    switch (apartado) {
      case 'Nuevo reporte':
      case 'Sin internet':
        return permisos.puedeCrearReportes;

      case 'Comentarios':
        return permisos.puedeComentar;

      case 'Categorías':
        return permisos.puedeAdministrarCategorias;

      case 'Estatus':
        return permisos.puedeAdministrarEstatus;

      case 'Revisión de imágenes':
        return permisos.puedeModerarReportes;

      default:
        return true;
    }
  }

  Future<void> action(Future<void> Function() callback, String success) async {
    setState(() => busy = true);

    try {
      await callback();

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } on FirebaseAuthException catch (e) {
      String mensaje = 'No se pudo completar la operación';

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          mensaje = 'La contraseña actual es incorrecta';
          break;

        case 'weak-password':
          mensaje = 'La nueva contraseña es demasiado débil';
          break;

        case 'requires-recent-login':
          mensaje = 'Debes iniciar sesión nuevamente';
          break;

        case 'network-request-failed':
          mensaje = 'Verifica tu conexión a internet';
          break;

        default:
          mensaje = e.message ?? mensaje;
      }

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensaje)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> changePassword() async {
    String old = '';
    String next = '';
    String confirm = '';

    bool hideOld = true;
    bool hideNext = true;
    bool hideConfirm = true;

    final form = GlobalKey<FormState>();

    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, update) {
          InputDecoration decoration(
            String label,
            bool hidden,
            VoidCallback toggle,
          ) {
            return InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
                onPressed: toggle,
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            );
          }

          return AlertDialog(
            title: const Text('Cambiar contraseña'),
            scrollable: true,
            content: SizedBox(
              width: 380,
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      obscureText: hideOld,
                      decoration: decoration(
                        'Contraseña actual',
                        hideOld,
                        () => update(() => hideOld = !hideOld),
                      ),
                      onChanged: (v) => old = v,
                      validator: (v) {
                        if ((v ?? '').isEmpty) {
                          return 'Escribe tu contraseña actual';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      obscureText: hideNext,
                      decoration: decoration(
                        'Nueva contraseña',
                        hideNext,
                        () => update(() => hideNext = !hideNext),
                      ),
                      onChanged: (v) => next = v,
                      validator: (v) {
                        if ((v ?? '').length < 6) {
                          return 'Mínimo 6 caracteres';
                        }

                        if (v == old) {
                          return 'Debe ser diferente a la actual';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      obscureText: hideConfirm,
                      decoration: decoration(
                        'Confirmar nueva contraseña',
                        hideConfirm,
                        () => update(() => hideConfirm = !hideConfirm),
                      ),
                      onChanged: (v) => confirm = v,
                      validator: (v) {
                        if ((v ?? '').isEmpty) {
                          return 'Confirma tu contraseña';
                        }

                        if (confirm != next) {
                          return 'Las contraseñas no coinciden';
                        }

                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),

              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _accent),
                onPressed: () {
                  if (form.currentState!.validate()) {
                    Navigator.pop(ctx, true);
                  }
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );

    if (accepted != true || !mounted) return;

    await action(() async {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null || user.email == null) {
        throw Exception('No hay una cuenta disponible');
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: old,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(next);
    }, 'Contraseña actualizada correctamente');
  }

  Future<void> account() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final repo = context.read<AuthenticationRepository>();

    final password = user.providerData.any((p) => p.providerId == 'password');

    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Mi cuenta'),
        
        children: [
          if (!permisos.esInvitado)
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Editar nombre / alias'),
            onTap: () async {
              Navigator.pop(context);
              await mostrarDialogoEditarNombre(this.context);
            },
          ),
          if (password)
            ListTile(
              leading: const Icon(Icons.lock_outline, color: _accent),
              title: const Text('Cambiar contraseña'),
              onTap: () {
                Navigator.pop(ctx);
                changePassword();
              },
            ),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Cerrar sesión',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(ctx);
              action(repo.logOut, 'Sesión cerrada');
            },
          ),
        ],
      ),
    );
  }

  void openSection((String, IconData, String) section) {
    if (section.$1 == 'Reportes') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ReportesPage()),
      );
      return;
    }
    if (!puedeAbrir(section.$1)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes permisos para acceder a este apartado'),
        ),
      );

      return;
    }

    if (section.$1 == 'Nuevo reporte') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ReporteScreen()),
      );
      return;
    }

    if (section.$1 == 'Sin internet') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PendientesScreen()),
      );
      return;
    }

    if (section.$1 == 'Revisión de imágenes') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const RevisionImagenesScreen(),
        ),
      );
      return;
    }

    if (section.$1 == 'Zonas prioritarias') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const ZonasPrioritariasScreen(),
        ),
      );
      return;
    }

    if (section.$1 == 'Ubicación') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const MapaReportesScreen()),
      );
      return;
    }

    if (section.$1 == 'Categorías') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CategoriasScreen()),
      );
      return;
    }

    if (section.$1 == 'Reportes cercanos') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ReportesCercanosScreen()),
      );
      return;
    }
    if (section.$1 == 'Notificaciones') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const NotificacionesPage(),),
        );
        return;
    }

    if (section.$1 == 'Estatus') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CatalogoEstatusPage()),
      );
      return;
    }

    if (section.$1 == 'Estadísticas') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const EstadisticasPage()),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
            title: Text(section.$1),
          ),

          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(section.$2, size: 72, color: _accent),

                  const SizedBox(height: 20),

                  Text(
                    section.$1,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(section.$3, textAlign: TextAlign.center),

                  const SizedBox(height: 16),

                  const Chip(label: Text('Próximamente · Solo interfaz')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get nombreRol {
    switch (widget.rol) {
      case 'administrador':
        return 'Administrador';

      case 'usuario':
        return 'Usuario registrado';

      default:
        return 'Invitado';
    }
  }

  IconData get iconoRol {
    switch (widget.rol) {
      case 'administrador':
        return Icons.admin_panel_settings_outlined;

      case 'usuario':
        return Icons.verified_user_outlined;

      default:
        return Icons.person_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<AuthenticationRepository>();

    final seccionesPermitidas = _sections
        .where((s) => puedeAbrir(s.$1))
        .toList();

    return Scaffold(
      bottomNavigationBar: const BannerConexion(),
      appBar: AppBar(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        title: const Text('Reportes ciudadanos'),
        actions: [
          StreamBuilder<int>(
            stream: FirebaseAuth.instance.currentUser != null &&
                    !FirebaseAuth.instance.currentUser!.isAnonymous
                ? NotificacionesRepository().observarConteoNoLeidas(
                    FirebaseAuth.instance.currentUser!.uid,
                  )
                : Stream.value(0),
            initialData: 0,
            builder: (context, snapshot) {
              final noLeidas = snapshot.data ?? 0;
              return IconButton(
                tooltip: 'Notificaciones',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NotificacionesPage(),
                    ),
                  );
                },
                icon: Badge(
                  isLabelVisible: noLeidas > 0,
                  label: Text(noLeidas > 9 ? '9+' : '$noLeidas'),
                  child: const Icon(Icons.notifications_none),
                ),
              );
            },
          ),

          IconButton(
            tooltip: 'Mi cuenta',
            onPressed: busy ? null : account,
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),

      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(color: _accent),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_city,
                      color: Colors.white,
                      size: 44,
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Reportes ciudadanos',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Icon(iconoRol, color: Colors.white70, size: 18),

                        const SizedBox(width: 8),

                        Text(
                          nombreRol,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('Inicio'),
                selected: true,
                onTap: () => Navigator.pop(context),
              ),

              for (final s in seccionesPermitidas)
                ListTile(
                  leading: Icon(s.$2),
                  title: Text(s.$1),
                  onTap: () {
                    Navigator.pop(context);
                    openSection(s);
                  },
                ),

              const Divider(),

              ListTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Mi cuenta'),
                onTap: busy
                    ? null
                    : () {
                        Navigator.pop(context);
                        account();
                      },
              ),

              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Cerrar sesión',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: busy
                    ? null
                    : () {
                        Navigator.pop(context);
                        action(repo.logOut, 'Sesión cerrada');
                      },
              ),
            ],
          ),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),

            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (busy) const LinearProgressIndicator(),

                const Text(
                  'Participa y mejora tu comunidad',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                if (permisos.esAdministrador)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1EFF0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings_outlined,
                          color: _accent,
                        ),

                        SizedBox(width: 10),

                        Expanded(
                          child: Text(
                            'Modo administrador',
                            style: TextStyle(
                              color: _accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (permisos.esInvitado)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE1EFF0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: _accent),

                        SizedBox(width: 10),

                        Expanded(
                          child: Text(
                            'Acceso de invitado. Inicia sesión con una cuenta para crear reportes.',
                          ),
                        ),
                      ],
                    ),
                  ),

                MapaReportesPreview(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MapaReportesScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                if (permisos.puedeCrearReportes)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ReporteScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo reporte'),
                  ),

                const SizedBox(height: 24),

                const Text(
                  'Servicios',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                LayoutBuilder(
                  builder: (context, constraints) {
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),

                      itemCount: seccionesPermitidas.length,

                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: constraints.maxWidth >= 900
                            ? 4
                            : constraints.maxWidth >= 560
                            ? 3
                            : 2,
                        mainAxisExtent: 155,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),

                      itemBuilder: (context, index) {
                        final s = seccionesPermitidas[index];

                        return Card(
                          color: Colors.white,
                          elevation: 0,
                          clipBehavior: Clip.antiAlias,

                          child: InkWell(
                            onTap: () => openSection(s),

                            child: Padding(
                              padding: const EdgeInsets.all(12),

                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xFFE1EFF0),
                                    foregroundColor: _accent,
                                    child: Icon(s.$2),
                                  ),

                                  const SizedBox(height: 8),

                                  Text(
                                    s.$1,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  Text(
                                    s.$3,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
