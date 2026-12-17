import 'package:formz/formz.dart';

enum EmailValidationError { empty, missingAt, invalid, invalidDomain }

class Email extends FormzInput<String, EmailValidationError> {
  const Email.pure() : super.pure('');

  const Email.dirty([super.value = '']) : super.dirty();

  static const dominiosPermitidos = {
    'gmail.com',
    'hotmail.com',
    'hotmail.es',
    'outlook.com',
    'outlook.es',
    'yahoo.com',
    'yahoo.com.mx',
    'yahoo.es',
    'live.com',
    'live.com.mx',
    'icloud.com',
    'proton.me',
    'protonmail.com',
    'msn.com',
  };

  static final RegExp _emailRegExp = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
  );

  @override
  EmailValidationError? validator(String value) {
    final correo = value.trim().toLowerCase();

    if (correo.isEmpty) {
      return EmailValidationError.empty;
    }

    if (!correo.contains('@')) {
      return EmailValidationError.missingAt;
    }

    if (!_emailRegExp.hasMatch(correo)) {
      return EmailValidationError.invalid;
    }

    final partes = correo.split('@');

    if (partes.first.startsWith('.') ||
        partes.first.endsWith('.') ||
        partes.first.contains('..')) {
      return EmailValidationError.invalid;
    }

    final dominio = partes.last;

    if (!dominiosPermitidos.contains(dominio)) {
      return EmailValidationError.invalidDomain;
    }

    return null;
  }

  String? get mensajeError {
    switch (displayError) {
      case EmailValidationError.empty:
        return 'Ingresa tu correo electrónico';

      case EmailValidationError.missingAt:
        return 'El correo debe contener el símbolo @';

      case EmailValidationError.invalid:
        return 'Ingresa un correo electrónico válido';

      case EmailValidationError.invalidDomain:
        return 'Utiliza Gmail, Hotmail, Outlook, Yahoo u otro dominio permitido';

      case null:
        return null;
    }
  }
}
