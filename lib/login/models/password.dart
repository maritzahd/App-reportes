import 'package:formz/formz.dart';

enum PasswordValidationError { empty, tooShort }

class Password extends FormzInput<String, PasswordValidationError> {
  const Password.pure() : super.pure('');

  const Password.dirty([super.value = '']) : super.dirty();

  @override
  PasswordValidationError? validator(String value) {
    if (value.isEmpty) {
      return PasswordValidationError.empty;
    }

    if (value.length < 6) {
      return PasswordValidationError.tooShort;
    }

    return null;
  }

  String? get mensajeError {
    switch (displayError) {
      case PasswordValidationError.empty:
        return 'Ingresa tu contraseña';

      case PasswordValidationError.tooShort:
        return 'La contraseña debe tener al menos 6 caracteres';

      case null:
        return null;
    }
  }
}
