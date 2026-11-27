import '../../domain/models/auth_session.dart';
import 'api_client.dart';

/// Servicio HTTP stateless para endpoints de autenticación y sesión (`/auth/*`, `/users/me*`).
class AuthApiService {
  const AuthApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'email': email.trim(),
        'password': password,
      },
    );
    final token = response.data?['access_token'] as String?;
    if (token == null || token.isEmpty) {
      throw const ApiException('No se recibió una sesión válida del servidor.');
    }
    return token;
  }

  Future<void> register({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final trimmedName = fullName?.trim();
    await _apiClient.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'email': email.trim(),
        'password': password,
        if (trimmedName != null && trimmedName.isNotEmpty) 'full_name': trimmedName,
      },
    );
  }

  Future<AuthSession> fetchCurrentSession() async {
    final userResponse = await _apiClient.get<Map<String, dynamic>>('/users/me');
    final onboardingResponse =
        await _apiClient.get<Map<String, dynamic>>('/users/me/onboarding');

    return AuthSession(
      user: UserModel.fromJson(userResponse.data!),
      onboarding: OnboardingProgress.fromOnboardingJson(onboardingResponse.data!),
    );
  }
}
