import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'authentication/bloc/authentication_bloc.dart';
import 'authentication/repository/authentication_repository.dart';
import 'login/view/login_page.dart';
import 'usuarios/acceso_usuario.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Supabase.initialize(
    url: 'https://qvobhgzmsvvlenkpjzde.supabase.co/rest/v1/',
    publishableKey: 'sb_publishable_FxB2HWmOMUv3NrJplIvp8g_c5biq_LY',
  );
  final authenticationRepository = AuthenticationRepository();

  await authenticationRepository.user.first;

  runApp(App(authenticationRepository: authenticationRepository));
}

class App extends StatelessWidget {
  const App({required this.authenticationRepository, super.key});

  final AuthenticationRepository authenticationRepository;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: authenticationRepository,
      child: BlocProvider(
        create: (_) => AuthenticationBloc(
          authenticationRepository: authenticationRepository,
        ),
        child: const AppView(),
      ),
    );
  }
}

class AppView extends StatelessWidget {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Reportes ciudadanos',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F6F8),
      ),
      home: BlocBuilder<AuthenticationBloc, AuthenticationState>(
        builder: (context, state) {
          switch (state.status) {
            case AuthenticationStatus.authenticated:
              final usuario = FirebaseAuth.instance.currentUser;

              if (usuario == null) {
                return const LoginPage();
              }

              return AccesoUsuario(
                key: ValueKey(usuario.uid),
                usuario: usuario,
              );

            case AuthenticationStatus.unauthenticated:
              return const LoginPage();
          }
        },
      ),
    );
  }
}
