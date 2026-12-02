import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/athlete_repository.dart';
import '../data/repositories/athlete_repository_remote.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/auth_repository_remote.dart';
import '../data/services/api_client.dart';
import '../data/services/athlete_api_service.dart';
import '../data/services/auth_api_service.dart';
import '../data/services/onboarding_draft_storage.dart';
import '../data/services/token_storage.dart';

/// Composición raíz de servicios y repositorios compartidos para producción.
List<SingleChildWidget> buildRemoteProviders({bool restoreOnStart = true}) {
  return [
    Provider<TokenStorage>(
      create: (_) => const SecureTokenStorage(),
    ),
    Provider<OnboardingDraftStorage>(
      create: (_) => const SecureOnboardingDraftStorage(),
    ),
    Provider<ApiClient>(
      create: (context) => ApiClient(
        tokenStorage: context.read<TokenStorage>(),
      ),
    ),
    Provider<AuthApiService>(
      create: (context) => AuthApiService(context.read<ApiClient>()),
    ),
    Provider<AthleteApiService>(
      create: (context) => AthleteApiService(context.read<ApiClient>()),
    ),
    Provider<AthleteRepository>(
      create: (context) => AthleteRepositoryRemote(
        apiService: context.read<AthleteApiService>(),
      ),
    ),
    ChangeNotifierProvider<AuthRepository>(
      create: (context) {
        final apiClient = context.read<ApiClient>();
        final repo = AuthRepositoryRemote(
          authApiService: context.read<AuthApiService>(),
          tokenStorage: context.read<TokenStorage>(),
        );
        apiClient.onUnauthorized = () {
          repo.logout();
        };
        if (restoreOnStart) {
          repo.restoreSession();
        }
        return repo;
      },
    ),
  ];
}
