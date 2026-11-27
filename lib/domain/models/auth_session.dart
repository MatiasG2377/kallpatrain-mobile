/// Estado global de sesión utilizado por el enrutador y los repositorios.
enum AuthStatus {
  checking,
  unauthenticated,
  onboarding,
  authenticated,
}

/// Cuenta de usuario devuelta por `/users/me`.
class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.role,
    required this.isActive,
    this.fullName,
  });

  final String id;
  final String email;
  final String? fullName;
  final String role;
  final bool isActive;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String?,
      role: json['role'] as String? ?? 'user',
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}

/// Progreso del onboarding del atleta desde `/users/me/onboarding`.
class OnboardingProgress {
  const OnboardingProgress({
    required this.step,
    required this.completed,
  });

  final int step;
  final bool completed;

  factory OnboardingProgress.fromOnboardingJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>? ?? const {};
    return OnboardingProgress(
      step: (profile['onboarding_step'] as num?)?.toInt() ?? 0,
      completed: profile['onboarding_completed'] as bool? ?? false,
    );
  }
}

/// Sesión autenticada completa en memoria.
class AuthSession {
  const AuthSession({
    required this.user,
    required this.onboarding,
  });

  final UserModel user;
  final OnboardingProgress onboarding;
}
