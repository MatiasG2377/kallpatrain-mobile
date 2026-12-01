import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/data/repositories/auth_repository.dart';
import 'package:kallpa_train/data/services/onboarding_draft_storage.dart';
import 'package:kallpa_train/domain/models/auth_session.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/main.dart';

import '../../fakes/fake_athlete_repository.dart';
import '../../fakes/fake_auth_repository.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'HomeScreen muestra cockpit diario, KPIs y navega entre Hoy, Plan, Mapa y Perfil',
    (tester) async {
      final authRepo = FakeAuthRepository(
        onboardingCompleted: true,
        initialSession: const AuthSession(
          user: UserModel(
            id: 'u-nav',
            email: 'matias@kallpatrain.com',
            fullName: 'Matias Gomez',
            role: 'user',
            isActive: true,
          ),
          onboarding: OnboardingProgress(step: 6, completed: true),
        ),
      )..restoreSession();

      final athleteRepo = FakeAthleteRepository(
        authRepository: authRepo,
        initialProfile: const UserProfile(
          id: 'p-nav',
          userId: 'u-nav',
          onboardingStep: 6,
          onboardingCompleted: true,
          primaryGoal: 'hybrid_performance',
          intensityPreference: 'challenging',
          strengthWeekdays: ['mon', 'wed', 'fri'],
          runningWeekdays: ['tue', 'sat'],
        ),
      );
      await athleteRepo.generatePlan();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthRepository>.value(value: authRepo),
            Provider<AthleteRepository>.value(value: athleteRepo),
            Provider<OnboardingDraftStorage>.value(
              value: MemoryOnboardingDraftStorage(),
            ),
          ],
          child: const KallpaTrainApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tab 0 · Hoy (Cockpit principal + barra inferior de 4 pestañas)
      expect(find.text('Hola, Matias Gomez'), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Plan'), findsOneWidget);
      expect(find.text('Mapa'), findsOneWidget);
      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('SESIONES SEMANA'), findsOneWidget);
      expect(find.text('MAPA FUERZA'), findsOneWidget);
      expect(find.text('PRÓXIMA META'), findsOneWidget);
      expect(find.text('ARTICULACIONES'), findsOneWidget);
      expect(find.text('Abrir Mi Plan'), findsOneWidget);

      // Cambiar a Tab 1 · Plan embebido
      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      expect(find.text('Mi Plan IA'), findsOneWidget);
      expect(find.text('Lunes · Fuerza y Estabilidad'), findsOneWidget);

      // Cambiar a Tab 2 · Mapa Muscular embebido
      await tester.tap(find.text('Mapa'));
      await tester.pumpAndSettle();
      expect(find.text('Mapa Muscular'), findsOneWidget);
      expect(find.text('Progreso por grupo muscular'), findsOneWidget);

      // Cambiar a Tab 3 · Perfil y Ajustes + botón seguro de Cerrar sesión
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Perfil y Ajustes'), findsOneWidget);
      expect(find.text('matias@kallpatrain.com'), findsOneWidget);
      expect(find.text('Splits semanales y reglas IA'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Cerrar sesión'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Iniciar sesión'), findsOneWidget);
    },
  );
}
