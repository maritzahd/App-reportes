import 'package:equatable/equatable.dart';

sealed class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object> get props => [];
}

// Se ejecuta cuando el usuario modifica el correo.
final class LoginEmailChanged extends LoginEvent {
  const LoginEmailChanged(this.email);

  final String email;

  @override
  List<Object> get props => [email];
}

// Se ejecuta cuando el usuario modifica la contraseña.
final class LoginPasswordChanged extends LoginEvent {
  const LoginPasswordChanged(this.password);

  final String password;

  @override
  List<Object> get props => [password];
}

// Se ejecuta cuando el usuario presiona el botón de iniciar sesión.
final class LoginSubmitted extends LoginEvent {
  const LoginSubmitted();
}
