import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../authentication/repository/authentication_repository.dart';

const _accent = Color(0xFF087F8C);
const _sections = <(String, IconData, String)>[
  ('Nuevo reporte', Icons.add_a_photo_outlined, 'Fotografía y descripción'),
  ('Ubicación', Icons.map_outlined, 'Ubicación de los reportes'),
  ('Categorías', Icons.category_outlined, 'Clasificación de reportes'),
  ('Reportes cercanos', Icons.radar, 'Cercanía y duplicados'),
  ('Estatus', Icons.assignment_turned_in_outlined, 'Seguimiento de reportes'),
  ('Comentarios', Icons.forum_outlined, 'Conversaciones en tiempo real'),
  ('Sin internet', Icons.cloud_off_outlined, 'Reportes y sincronización'),
  ('Notificaciones', Icons.notifications_none, 'Avisos y novedades'),
  ('Reportes', Icons.list_alt, 'Consulta de reportes'),
  ('Desafíos', Icons.emoji_events_outlined, 'Metas y participación'),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool busy = false;
  Future<void> action(Future<void> Function() callback, String success) async {
    setState(() => busy = true);
    try {
      await callback();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> changePassword() async {
    String old = '', next = '';
    final form = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Cambiar contraseña'),
      content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña actual'), onChanged: (v) => old = v, validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña' : null),
        TextFormField(obscureText: true, decoration: const InputDecoration(labelText: 'Nueva contraseña'), onChanged: (v) => next = v, validator: (v) => (v ?? '').length < 6 ? 'Mínimo 6 caracteres' : null),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('Guardar'))],
    ));
    if (accepted != true || !mounted) return;
    await action(() async {
      final user = FirebaseAuth.instance.currentUser!;
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: old));
      await user.updatePassword(next);
    }, 'Contraseña actualizada');
  }

  void openSection((String, IconData, String) section) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => Scaffold(
      appBar: AppBar(title: Text(section.$1)),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(section.$2, size: 72, color: _accent),
        const SizedBox(height: 20),
        Text(section.$1, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(section.$3, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        const Chip(label: Text('Próximamente · Solo interfaz')),
      ]))),
    )));
  }

  Future<void> account() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final password = user.providerData.any((p) => p.providerId == 'password');
    await showDialog<void>(context: context, builder: (ctx) => SimpleDialog(
      title: const Text('Mi cuenta'),
      children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(user.email ?? 'Invitado')),
        if (password) SimpleDialogOption(onPressed: () { Navigator.pop(ctx); changePassword(); }, child: const Text('Cambiar contraseña')),
        if (password && !user.emailVerified) SimpleDialogOption(onPressed: () { Navigator.pop(ctx); action(user.sendEmailVerification, 'Revisa tu correo'); }, child: const Text('Verificar correo')),
        SimpleDialogOption(onPressed: () { Navigator.pop(ctx); action(() async { await user.reload(); }, 'Información actualizada'); }, child: const Text('Actualizar información de sesión')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<AuthenticationRepository>();
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.isAnonymous == true ? 'Invitado' : user?.displayName ?? user?.email ?? 'Usuario';
    return Scaffold(
      appBar: AppBar(backgroundColor: _accent, foregroundColor: Colors.white, title: const Text('Reportes ciudadanos'), actions: [
        IconButton(tooltip: 'Notificaciones', onPressed: () => openSection(_sections[7]), icon: const Icon(Icons.notifications_none)),
        IconButton(tooltip: 'Mi cuenta', onPressed: busy ? null : account, icon: const Icon(Icons.account_circle_outlined)),
      ]),
      drawer: Drawer(child: SafeArea(child: ListView(padding: EdgeInsets.zero, children: [
        DrawerHeader(decoration: const BoxDecoration(color: _accent), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.location_city, color: Colors.white, size: 44),
          const SizedBox(height: 12),
          const Text('Reportes ciudadanos', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
        ])),
        const ListTile(leading: Icon(Icons.home_outlined), title: Text('Inicio'), selected: true),
        for (final s in _sections) ListTile(leading: Icon(s.$2), title: Text(s.$1), onTap: () { Navigator.pop(context); openSection(s); }),
        const Divider(),
        ListTile(leading: const Icon(Icons.manage_accounts_outlined), title: const Text('Mi cuenta'), onTap: busy ? null : () { Navigator.pop(context); account(); }),
        ListTile(leading: const Icon(Icons.logout), title: const Text('Cerrar sesión'), onTap: busy ? null : () { Navigator.pop(context); action(repo.logOut, 'Sesión cerrada'); }),
      ]))),
      body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1200), child: ListView(padding: const EdgeInsets.all(20), children: [
        if (busy) const LinearProgressIndicator(),
        Text('Hola, $name', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const Text('Participa y mejora tu comunidad'),
        const SizedBox(height: 20),
        Container(height: 180, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xFFE1EFF0), borderRadius: BorderRadius.circular(20)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.map_outlined, size: 56, color: _accent),
          const Text('Mapa de reportes', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const Text('Vista previa · Mapa aún no conectado'),
          TextButton(onPressed: () => openSection(_sections[1]), child: const Text('Ver apartado')),
        ])),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: () => openSection(_sections[0]), icon: const Icon(Icons.add), label: const Text('Nuevo reporte')),
        const SizedBox(height: 24),
        const Text('Servicios', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) => GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _sections.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: constraints.maxWidth >= 900 ? 4 : constraints.maxWidth >= 560 ? 3 : 2, mainAxisExtent: 155, crossAxisSpacing: 12, mainAxisSpacing: 12), itemBuilder: (context, index) {
          final s = _sections[index];
          return Card(color: Colors.white, elevation: 0, clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => openSection(s), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(backgroundColor: const Color(0xFFE1EFF0), foregroundColor: _accent, child: Icon(s.$2)),
            const SizedBox(height: 8),
            Text(s.$1, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(s.$3, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]))));
        })),
      ])))),
    );
  }
}
