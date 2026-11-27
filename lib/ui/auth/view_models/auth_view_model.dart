import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

typedef LoginCredentials = ({String email, String password});
typedef RegisterInput = ({String email, String password, String? fullName});

/// ViewModel de autenticación siguiendo el patrón MVVM + Command de Flutter.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this.authRepository}) {
    login = Command1(_login);
    register = Command1(_register);
  }

  final AuthRepository authRepository;

  late final Command1<void, LoginCredentials> login;
  late final Command1<void, RegisterInput> register;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isBusy => login.running || register.running;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<Result<void>> _login(LoginCredentials credentials) async {
    clearError();
    final result = await authRepository.login(
      email: credentials.email,
      password: credentials.password,
    );
    return _mapOutcome(result);
  }

  Future<Result<void>> _register(RegisterInput input) async {
    clearError();
    final result = await authRepository.register(
      email: input.email,
      password: input.password,
      fullName: input.fullName,
    );
    return _mapOutcome(result);
  }

  Result<void> _mapOutcome<T>(Result<T> outcome) {
    switch (outcome) {
      case Ok():
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = error is ApiException
            ? error.message
            : 'No se pudo completar la solicitud. Intenta de nuevo.';
        notifyListeners();
        return Result.error(error);
    }
  }

  static String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Ingresa tu correo electrónico.';
    }
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(text)) {
      return 'Ingresa un correo electrónico válido.';
    }
    return null;
  }

  static String? validatePassword(String? value, {bool requireMinLength = false}) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Ingresa tu contraseña.';
    }
    if (requireMinLength && text.length < 8) {
      return 'Usa al menos 8 caracteres.';
    }
    return null;
  }

  @override
  void dispose() {
    login.dispose();
    register.dispose();
    super.dispose();
  }
}
