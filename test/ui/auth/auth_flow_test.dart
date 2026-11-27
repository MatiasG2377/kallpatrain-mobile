import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/data/repositories/auth_repository.dart';
import 'package:kallpa_train/data/services/onboarding_draft_storage.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/main.dart';

import '../../fakes/fake_athlete_repository.dart';
import '../../fakes/fake_auth_repository.dart';

Widget _buildTestApp(
  FakeAuthRepository authRepository, {
  AthleteRepository? athleteRepository,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthRepository>.value(value: authRepository),
      Provider<AthleteRepository>.value(
        value: athleteRepository ??
            FakeAthleteRepository(authRepository: authRepository),
      ),
      Provider<OnboardingDraftStorage>.value(
        value: MemoryOnboardingDraftStorage(),
      ),
    ],
    child: const KallpaTrainApp(),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Login validates empty fields, signs in to onboarding, and logs out',
      (tester) async {
    final repo = FakeAuthRepository()..restoreSession();
    await tester.pumpWidget(_buildTestApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.textContaining('JWT'), findsNothing);

    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa tu correo electrónico.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'Password123!');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Sobre ti'), findsOneWidget);
    expect(find.text('Paso 1 de 6'), findsOneWidget);

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('Login displays inline API error on invalid credentials', (tester) async {
    final repo = FakeAuthRepository(shouldFailLogin: true)..restoreSession();
    await tester.pumpWidget(_buildTestApp(repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('Register route navigates via bottom link and creates account',
      (tester) async {
    final repo = FakeAuthRepository()..restoreSession();
    await tester.pumpWidget(_buildTestApp(repo));
    await tester.pumpAndSettle();

    final goRegister = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('Regístrate'),
    );
    await tester.ensureVisible(goRegister);
    await tester.tap(goRegister);
    await tester.pumpAndSettle();

    expect(find.text('Crear cuenta'), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField).at(0), 'Carlos Vega');
    await tester.enterText(find.byType(TextFormField).at(1), 'carlos@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'Password123!');
    await tester.enterText(find.byType(TextFormField).at(3), 'Different123!');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(3), 'Password123!');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Sobre ti'), findsOneWidget);
  });

  testWidgets('Completed onboarding routes directly to home evolution destination',
      (tester) async {
    final authRepo = FakeAuthRepository(onboardingCompleted: true)..restoreSession();
    final athleteRepo = FakeAthleteRepository(
      authRepository: authRepo,
      initialProfile: const UserProfile(
        id: 'prof-1',
        userId: '11111111-1111-1111-1111-111111111111',
        onboardingStep: 6,
        onboardingCompleted: true,
        primaryGoal: 'hybrid_performance',
        strengthWeekdays: ['mon', 'wed', 'fri'],
        runningWeekdays: ['tue', 'sat'],
      ),
    );
    await tester.pumpWidget(
      _buildTestApp(authRepo, athleteRepository: athleteRepo),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'Password123!');
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Tu evolución'), findsOneWidget);
    expect(find.text('Fuerza + Running (Híbrido)'), findsOneWidget);
  });
}
