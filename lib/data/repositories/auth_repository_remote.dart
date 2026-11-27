import '../../domain/models/auth_session.dart';
import '../../utils/result.dart';
import '../services/api_client.dart';
import '../services/auth_api_service.dart';
import '../services/token_storage.dart';
import 'auth_repository.dart';

/// Implementación remota de [AuthRepository] respaldada por `kallpatrain-api`.
class AuthRepositoryRemote extends AuthRepository {
  AuthRepositoryRemote({
    required this.authApiService,
    required this.tokenStorage,
  });

  final AuthApiService authApiService;
  final TokenStorage tokenStorage;

  AuthStatus _status = AuthStatus.checking;
  AuthSession? _session;

  @override
  AuthStatus get status => _status;

  @override
  AuthSession? get session => _session;

  @override
  Future<Result<AuthSession?>> restoreSession() async {
    _status = AuthStatus.checking;
    notifyListeners();

    try {
      final token = await tokenStorage.readToken();
      if (token == null || token.isEmpty) {
        _setUnauthenticated();
        return const Result.ok(null);
      }

      final restored = await authApiService.fetchCurrentSession();
      _applySession(restored);
      return Result.ok(restored);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await tokenStorage.clearToken();
        _setUnauthenticated();
        return const Result.ok(null);
      }
      _setUnauthenticated();
      return Result.error(e);
    } on Exception catch (e) {
      _setUnauthenticated();
      return Result.error(e);
    }
  }

  @override
  Future<Result<AuthSession?>> refreshSession() async {
    try {
      final token = await tokenStorage.readToken();
      if (token == null || token.isEmpty) {
        _setUnauthenticated();
        return const Result.ok(null);
      }
      final current = await authApiService.fetchCurrentSession();
      _applySession(current);
      return Result.ok(current);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await tokenStorage.clearToken();
        _setUnauthenticated();
        return const Result.ok(null);
      }
      return Result.error(e);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final token = await authApiService.login(email: email, password: password);
      await tokenStorage.saveToken(token);
      final current = await authApiService.fetchCurrentSession();
      _applySession(current);
      return Result.ok(current);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<AuthSession>> register({
    required String email,
    required String password,
    String? fullName,
  }) async {
    try {
      await authApiService.register(
        email: email,
        password: password,
        fullName: fullName,
      );
      return login(email: email, password: password);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await tokenStorage.clearToken();
      _setUnauthenticated();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  void _applySession(AuthSession next) {
    _session = next;
    _status = next.onboarding.completed
        ? AuthStatus.authenticated
        : AuthStatus.onboarding;
    notifyListeners();
  }

  void _setUnauthenticated() {
    _session = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
