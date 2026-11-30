import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth_repository.dart';
import '../domain/models/auth_session.dart';
import '../ui/auth/widgets/login_screen.dart';
import '../ui/auth/widgets/register_screen.dart';
import '../ui/core/widgets/splash_screen.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/onboarding/widgets/onboarding_screen.dart';
import '../ui/plan/widgets/body_progress_screen.dart';
import '../ui/plan/widgets/plan_screen.dart';
import '../ui/plan/widgets/weekly_customization_screen.dart';
import 'routes.dart';

/// Crea la configuración declarativa de [GoRouter] sincronizada con [AuthRepository].
GoRouter createAppRouter(AuthRepository authRepository) {
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: authRepository,
    redirect: (context, state) => _guardRedirect(authRepository, state),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: Routes.profileEdit,
        builder: (context, state) => const OnboardingScreen(isEditing: true),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) {
          final repo = context.read<AuthRepository>();
          final session = repo.session;
          if (session == null) return const SplashScreen();
          return HomeScreen(session: session);
        },
      ),
      GoRoute(
        path: Routes.plan,
        builder: (context, state) => const PlanScreen(),
      ),
      GoRoute(
        path: Routes.weeklyCustomization,
        builder: (context, state) => const WeeklyCustomizationScreen(),
      ),
      GoRoute(
        path: Routes.bodyProgress,
        builder: (context, state) => const BodyProgressScreen(),
      ),
    ],
  );
}

String? _guardRedirect(AuthRepository authRepository, GoRouterState state) {
  final location = state.matchedLocation;

  switch (authRepository.status) {
    case AuthStatus.checking:
      return location == Routes.splash ? null : Routes.splash;
    case AuthStatus.unauthenticated:
      if (location == Routes.login || location == Routes.register) {
        return null;
      }
      return Routes.login;
    case AuthStatus.onboarding:
      return location.startsWith(Routes.onboarding) ? null : Routes.onboarding;
    case AuthStatus.authenticated:
      final isGateRoute = location == Routes.splash ||
          location == Routes.login ||
          location == Routes.register ||
          location == Routes.onboarding;
      return isGateRoute ? Routes.home : null;
  }
}
