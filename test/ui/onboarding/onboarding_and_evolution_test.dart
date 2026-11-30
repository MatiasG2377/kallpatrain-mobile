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

Widget _buildApp(
  FakeAuthRepository authRepo,
  FakeAthleteRepository athleteRepo, {
  OnboardingDraftStorage? draftStorage,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthRepository>.value(value: authRepo),
      Provider<AthleteRepository>.value(value: athleteRepo),
      Provider<OnboardingDraftStorage>.value(
        value: draftStorage ?? MemoryOnboardingDraftStorage(),
      ),
    ],
    child: const KallpaTrainApp(),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'Completes 6-step onboarding with PAR-Q, inline limitation, consent check and lands on Home',
      (tester) async {
    final authRepo = FakeAuthRepository(
      initialSession: const AuthSession(
        user: UserModel(
          id: 'u-1',
          email: 'ana@example.com',
          fullName: 'Ana Torres',
          role: 'user',
          isActive: true,
        ),
        onboarding: OnboardingProgress(step: 0, completed: false),
      ),
    )..restoreSession();
    final athleteRepo = FakeAthleteRepository(authRepository: authRepo);

    await tester.pumpWidget(_buildApp(authRepo, athleteRepo));
    await tester.pumpAndSettle();

    // Paso 1: Sobre ti (muestra ciclo solo si es mujer luego)
    expect(find.text('Paso 1 de 6'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('estatura'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '165');
    await tester.enterText(find.byType(TextFormField).at(1), '61.5');
    await tester.ensureVisible(find.text('Mujer'));
    await tester.tap(find.text('Mujer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Paso 2: Motivación y temporada
    expect(find.text('Paso 2 de 6'), findsOneWidget);
    expect(find.text('Motivación y metas'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Paso 3: Semana y estilo de vida
    expect(find.text('Paso 3 de 6'), findsOneWidget);
    expect(find.text('Tu semana y estilo de vida'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Paso 4: Espacio y equipo
    expect(find.text('Paso 4 de 6'), findsOneWidget);
    await tester.ensureVisible(find.text('Mancuernas'));
    await tester.tap(find.text('Mancuernas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Paso 5: Salud, PAR-Q, molestias inline sin botón extra y ciclo menstrual visible para Mujer
    expect(find.text('Paso 5 de 6'), findsOneWidget);
    expect(find.text('Salud y seguridad'), findsOneWidget);

    // Activar primera pregunta PAR-Q -> muestra alerta de autorización médica
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('autorización médica'), findsOneWidget);

    // Tocar zona de lesión directamente inline sin botón separado "Agregar"
    await tester.ensureVisible(find.text('Dolor lateral de rodilla'));
    await tester.tap(find.text('Dolor lateral de rodilla'));
    await tester.pumpAndSettle();
    expect(find.text('Molestia actual'), findsOneWidget);

    // Verificar bloque opcional de ciclo menstrual visible por biologicalSex == female
    await tester.ensureVisible(find.text('Considerar ciclo menstrual (opcional)'));
    expect(find.text('Considerar ciclo menstrual (opcional)'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Paso 6: Marcas adaptativas (principiante no ve Sentadilla/1RM) + consentimiento obligatorio
    expect(find.text('Paso 6 de 6'), findsOneWidget);
    expect(find.text('Sentadilla (kg)'), findsNothing);

    await tester.tap(find.text('Finalizar perfil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Acepta los términos'), findsOneWidget);

    await tester.ensureVisible(
      find.text('Acepto los términos y condiciones de uso de KallpaTrain.'),
    );
    await tester.tap(
      find.text('Acepto los términos y condiciones de uso de KallpaTrain.'),
    );
    await tester.ensureVisible(
      find.text(
        'Autorizo el uso de mis datos físicos y de salud para personalizar mis entrenamientos.',
      ),
    );
    await tester.tap(
      find.text(
        'Autorizo el uso de mis datos físicos y de salud para personalizar mis entrenamientos.',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finalizar perfil'));
    await tester.pumpAndSettle();

    // Aterriza en Home con aviso de seguridad PAR-Q, peso inicial y molestia guardada inline
    expect(find.text('Tu evolución'), findsOneWidget);
    expect(find.textContaining('Aviso de seguridad activo'), findsOneWidget);
    expect(find.text('61.5 kg'), findsOneWidget);
    await tester.ensureVisible(find.text('Dolor lateral de rodilla'));
    expect(find.text('Dolor lateral de rodilla'), findsOneWidget);
  });

  testWidgets('Restores unsaved local draft after unexpected app restart mid-step',
      (tester) async {
    final draftStorage = MemoryOnboardingDraftStorage();
    final authRepo = FakeAuthRepository(
      initialSession: const AuthSession(
        user: UserModel(
          id: 'u-draft',
          email: 'draft@example.com',
          fullName: 'Lucía',
          role: 'user',
          isActive: true,
        ),
        onboarding: OnboardingProgress(step: 0, completed: false),
      ),
    )..restoreSession();
    final athleteRepo = FakeAthleteRepository(authRepository: authRepo);

    await tester.pumpWidget(
      _buildApp(authRepo, athleteRepo, draftStorage: draftStorage),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '171');
    await tester.enterText(find.byType(TextFormField).at(1), '66.0');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // Simular cierre y reapertura sin haber tocado "Continuar"
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _buildApp(authRepo, athleteRepo, draftStorage: draftStorage),
    );
    await tester.pumpAndSettle();

    expect(find.text('171'), findsOneWidget);
    expect(find.text('66.0'), findsOneWidget);
  });

  testWidgets('Restores unsaved inline limitations from encrypted draft mid-step',
      (tester) async {
    final draftStorage = MemoryOnboardingDraftStorage();
    final authRepo = FakeAuthRepository(
      initialSession: const AuthSession(
        user: UserModel(
          id: 'u-lim',
          email: 'lim@example.com',
          fullName: 'Sofía',
          role: 'user',
          isActive: true,
        ),
        onboarding: OnboardingProgress(step: 4, completed: false),
      ),
    )..restoreSession();
    final athleteRepo = FakeAthleteRepository(
      authRepository: authRepo,
      initialProfile: const UserProfile(
        id: 'p-lim',
        userId: 'u-lim',
        onboardingStep: 4,
        onboardingCompleted: false,
        heightCm: 165,
        weightKg: 60,
      ),
    );

    await tester.pumpWidget(
      _buildApp(authRepo, athleteRepo, draftStorage: draftStorage),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Molestia lumbar'));
    await tester.tap(find.text('Molestia lumbar'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Molestia actual'), findsOneWidget);

    // Simular cierre sin pulsar "Continuar"
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _buildApp(authRepo, athleteRepo, draftStorage: draftStorage),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Molestia actual'));
    expect(find.text('Molestia actual'), findsOneWidget);
  });

  testWidgets('Intermediate experience unlocks advanced marks and logs progress on Home',
      (tester) async {
    final authRepo = FakeAuthRepository(
      initialSession: const AuthSession(
        user: UserModel(
          id: 'u-2',
          email: 'exp@example.com',
          fullName: 'Carlos',
          role: 'user',
          isActive: true,
        ),
        onboarding: OnboardingProgress(step: 5, completed: false),
      ),
    )..restoreSession();

    final athleteRepo = FakeAthleteRepository(
      authRepository: authRepo,
      initialProfile: const UserProfile(
        id: 'p-2',
        userId: 'u-2',
        onboardingStep: 5,
        onboardingCompleted: false,
        heightCm: 176,
        weightKg: 74,
        biologicalSex: 'male',
        strengthExperience: 'intermediate',
        runningExperience: 'intermediate',
        strengthWeekdays: ['mon', 'wed', 'fri'],
        runningWeekdays: ['tue', 'sat'],
      ),
    );

    await tester.pumpWidget(_buildApp(authRepo, athleteRepo));
    await tester.pumpAndSettle();

    expect(find.text('Paso 6 de 6'), findsOneWidget);
    expect(find.text('Sentadilla (kg)'), findsOneWidget);

    await tester.ensureVisible(
      find.text('Acepto los términos y condiciones de uso de KallpaTrain.'),
    );
    await tester.tap(
      find.text('Acepto los términos y condiciones de uso de KallpaTrain.'),
    );
    await tester.tap(
      find.text(
        'Autorizo el uso de mis datos físicos y de salud para personalizar mis entrenamientos.',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finalizar perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Abrir Mi Plan'), findsOneWidget);
    expect(find.text('Tu evolución'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Registrar avance'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar avance'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '72.4');
    await tester.tap(find.text('Guardar registro'));
    await tester.pumpAndSettle();

    expect(find.text('72.4 kg'), findsOneWidget);
  });
}
