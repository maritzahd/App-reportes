import 'package:equatable/equatable.dart';

/// Modelo que representa a un usuario de la aplicación.
class User extends Equatable {
  const User({required this.id, this.email, this.name, this.photo});

  /// Correo electrónico del usuario.
  final String? email;

  /// Identificador único del usuario en Firebase.
  final String id;

  /// Nombre del usuario.
  final String? name;

  /// URL de la fotografía del usuario.
  final String? photo;

  /// Usuario vacío que representa una sesión no autenticada.
  static const empty = User(id: '');

  /// Indica si existe un usuario autenticado.
  bool get isNotEmpty => id.isNotEmpty;

  /// Indica si no existe un usuario autenticado.
  bool get isEmpty => id.isEmpty;

  @override
  List<Object?> get props => [email, id, name, photo];
}
