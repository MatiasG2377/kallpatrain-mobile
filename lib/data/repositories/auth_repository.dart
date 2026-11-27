import 'package:flutter/foundation.dart';

import '../../domain/models/auth_session.dart';
import '../../utils/result.dart';

/// Fuente de verdad para el estado de sesión autenticado y su enrutamiento.
abstract class AuthRepository extends ChangeNotifier {
  AuthStatus get status;
  AuthSession? get session;

  Future<Result<AuthSession?>> restoreSession();

  Future<Result<AuthSession?>> refreshSession();

  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  });

  Future<Result<AuthSession>> register({
    required String email,
    required String password,
    String? fullName,
  });

  Future<Result<void>> logout();
}
