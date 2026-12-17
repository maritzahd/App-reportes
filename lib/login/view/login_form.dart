import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:formz/formz.dart';

import '../bloc/login_bloc.dart';
import '../../authentication/repository/authentication_repository.dart';

import 'package:flutter/foundation.dart';

import '../bloc/login_event.dart';
import '../bloc/login_state.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool ocultar = true;
  bool creando = false;
  bool ocultarConfirmacion = true;
  String confirmacion = '';
  bool ocupado = false;

  Future<void> _action(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    if (ocupado) return;
    setState(() => ocupado = true);
    try {
      await action();
    } catch (e) {
      if (context.mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginBloc, LoginState>(
      builder: (context, state) {
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.location_city_rounded,
                  size: 80,
                  color: Color(0xFF087F8C),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Reportes ciudadanos',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text(
                  creando
                      ? 'Registra una cuenta nueva'
                      : 'Inicia sesión para continuar',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),

                const SizedBox(height: 32),

                // Campo de correo electrónico.
                TextFormField(
                  enabled: !ocupado,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (email) {
                    context.read<LoginBloc>().add(
                      LoginEmailChanged(email.trim()),
                    );
                  },
                  decoration: InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    errorText: state.email.mensajeError,
                  ),
                ),

                const SizedBox(height: 20),

                // Campo de contraseña.
                TextFormField(
                  enabled: !ocupado,
                  obscureText: ocultar,
                  textInputAction: TextInputAction.done,
                  onChanged: (password) {
                    context.read<LoginBloc>().add(
                      LoginPasswordChanged(password),
                    );
                  },
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => ocultar = !ocultar),
                      icon: Icon(
                        ocultar
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    errorText: state.password.mensajeError,
                  ),
                ),

                if (creando) ...[
                  const SizedBox(height: 20),
                  TextFormField(
                    enabled: !ocupado,
                    obscureText: ocultarConfirmacion,
                    onChanged: (v) => setState(() => confirmacion = v),
                    decoration: InputDecoration(
                      labelText: 'Confirmar contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: ocultarConfirmacion
                            ? 'Mostrar contraseña'
                            : 'Ocultar contraseña',
                        onPressed: () => setState(
                          () => ocultarConfirmacion = !ocultarConfirmacion,
                        ),
                        icon: Icon(
                          ocultarConfirmacion
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      errorText:
                          confirmacion.isNotEmpty &&
                              confirmacion != state.password.value
                          ? 'Las contraseñas no coinciden'
                          : null,
                    ),
                  ),
                ],
                const SizedBox(height: 28),

                // Botón para iniciar sesión.
                ElevatedButton(
                  onPressed:
                      state.isValid &&
                          !ocupado &&
                          (!creando || confirmacion == state.password.value) &&
                          state.status != FormzSubmissionStatus.inProgress
                      ? () {
                          if (creando) {
                            _action(
                              context,
                              () => context
                                  .read<AuthenticationRepository>()
                                  .signUp(
                                    email: state.email.value.trim(),
                                    password: state.password.value,
                                  ),
                            );
                          } else {
                            context.read<LoginBloc>().add(
                              const LoginSubmitted(),
                            );
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF087F8C),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child:
                      ocupado ||
                          state.status == FormzSubmissionStatus.inProgress
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          creando ? 'Registrarme' : 'Iniciar sesión',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
                TextButton(
                  onPressed:
                      ocupado ||
                          state.status == FormzSubmissionStatus.inProgress
                      ? null
                      : () => setState(() {
                          creando = !creando;
                          confirmacion = '';
                          ocultar = true;
                          ocultarConfirmacion = true;
                        }),
                  child: Text(
                    creando
                        ? '¿Ya tienes cuenta? Inicia sesión'
                        : '¿No tienes cuenta? Crear cuenta',
                  ),
                ),
                if (!creando) ...[
                  TextButton(
                    onPressed:
                        ocupado ||
                            state.status == FormzSubmissionStatus.inProgress ||
                            !state.email.isValid
                        ? null
                        : () => _action(context, () async {
                            await context
                                .read<AuthenticationRepository>()
                                .reset(state.email.value.trim());
                            if (context.mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Revisa tu correo para cambiar la contraseña',
                                  ),
                                ),
                              );
                          }),
                    child: const Text('Olvidé mi contraseña'),
                  ),
                  OutlinedButton(
                    onPressed:
                        !ocupado &&
                            state.status != FormzSubmissionStatus.inProgress &&
                            (kIsWeb ||
                                defaultTargetPlatform == TargetPlatform.android)
                        ? () => _action(
                            context,
                            context.read<AuthenticationRepository>().google,
                          )
                        : null,
                    child: const Text('Entrar con Google'),
                  ),
                  TextButton(
                    onPressed:
                        ocupado ||
                            state.status == FormzSubmissionStatus.inProgress
                        ? null
                        : () => _action(
                            context,
                            context.read<AuthenticationRepository>().anonymous,
                          ),
                    child: const Text('Entrar como invitado'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
