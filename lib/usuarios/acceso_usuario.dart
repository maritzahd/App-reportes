import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../home/home_page.dart';
import 'usuario_servicio.dart';

class AccesoUsuario extends StatefulWidget {
  final User usuario;

  const AccesoUsuario({super.key, required this.usuario});

  @override
  State<AccesoUsuario> createState() => _AccesoUsuarioState();
}

class _AccesoUsuarioState extends State<AccesoUsuario> {
  final UsuarioServicio servicio = UsuarioServicio();

  late Future<void> registro;
  late Stream<String> roles;

  @override
  void initState() {
    super.initState();

    registro = servicio.guardarUsuario(widget.usuario);
    roles = servicio.escucharRol(widget.usuario.uid);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: registro,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 60,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No se pudo consultar tu perfil',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          registro = servicio.guardarUsuario(widget.usuario);
                        });
                      },
                      child: const Text('Reintentar'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                      },
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return StreamBuilder<String>(
          stream: roles,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('No se pudieron consultar los permisos'),
                      TextButton(
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                        },
                        child: const Text('Cerrar sesión'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final rol = widget.usuario.isAnonymous
                ? 'invitado'
                : snapshot.data!;

            return HomePage(rol: rol);
          },
        );
      },
    );
  }
}
