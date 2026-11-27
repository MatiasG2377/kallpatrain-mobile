import 'package:kallpa_train/data/repositories/auth_repository.dart';
import 'package:kallpa_train/data/services/api_client.dart';
import 'package:kallpa_train/domain/models/auth_session.dart';
import 'package:kallpa_train/utils/result.dart';

/// Implementación en memoria de [AuthRepository] para pruebas de rutas y UI.
class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository({
    this.shouldFailLogin = false,
    this.onboardingCompleted = false,
    AuthSession? initialSession,
  }) : _session = initialSession;

  bool shouldFailLogin;
  bool onboardingCompleted;
  AuthStatus _status = AuthStatus.checking;
  AuthSession? _session;

  @override
  AuthStatus get status => _status;

  @override
  AuthSession? get session => _session;

  @override
  Future<Result<AuthSession?>> restoreSession() async {
    if (_session == null) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return const Result.ok(null);
    }
    _status = _session!.onboarding.completed
        ? AuthStatus.authenticated
        : AuthStatus.onboarding;
    notifyListeners();
    return Result.ok(_session);
  }

  @override
  Future<Result<AuthSession?>> refreshSession() => restoreSession();

  void markOnboardingCompleted() {
    if (_session == null) return;
    _session = AuthSession(
      user: _session!.user,
      onboarding: const OnboardingProgress(step: 6, completed: true),
    );
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    if (shouldFailLogin) {
      return const Result.error(
        ApiException('Correo o contraseña incorrectos.', statusCode: 401),
      );
    }
    _session = AuthSession(
      user: UserModel(
        id: '11111111-1111-1111-1111-111111111111',
        email: email.trim().toLowerCase(),
        fullName: 'Ana Torres',
        role: 'user',
        isActive: true,
      ),
      onboarding: OnboardingProgress(
        step: onboardingCompleted ? 4 : 0,
        completed: onboardingCompleted,
      ),
    );
    _status = onboardingCompleted ? AuthStatus.authenticated : AuthStatus.onboarding;
    notifyListeners();
    return Result.ok(_session!);
  }

  @override
  Future<Result<AuthSession>> register({
    required String email,
    required String password,
    String? fullName,
  }) async {
    _session = AuthSession(
      user: UserModel(
        id: '22222222-2222-2222-2222-222222222222',
        email: email.trim().toLowerCase(),
        fullName: fullName?.trim(),
        role: 'user',
        isActive: true,
      ),
      onboarding: const OnboardingProgress(step: 0, completed: false),
    );
    _status = AuthStatus.onboarding;
    notifyListeners();
    return Result.ok(_session!);
  }

  @override
  Future<Result<void>> logout() async {
    _session = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
    return const Result.ok(null);
  }
}
