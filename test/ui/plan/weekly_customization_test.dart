import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/ui/core/themes/app_theme.dart';
import 'package:kallpa_train/ui/plan/widgets/weekly_customization_screen.dart';
import 'package:kallpa_train/utils/result.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_athlete_repository.dart';

void main() {
  testWidgets(
    'WeeklyCustomizationScreen permite regla libre diaria, addons y combinar Brazos + Pecho + CACO',
    (tester) async {
      final repo = FakeAthleteRepository(
        initialProfile: const UserProfile(
          id: 'prof-custom',
          userId: '11111111-1111-1111-1111-111111111111',
          onboardingStep: 6,
          onboardingCompleted: true,
        ),
      );

      await tester.pumpWidget(
        Provider<AthleteRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => const WeeklyCustomizationScreen(),
                        ),
                      );
                    },
                    child: const Text('Abrir editor'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir editor'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'Todos los días un poco de pierna y glúteo como rehabilitación de rodilla.',
      );

      await tester.scrollUntilVisible(
        find.text('Lun'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lun'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Brazos y Hombros'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brazos y Hombros'));
      await tester.tap(find.text('Pecho'));
      await tester.tap(find.text('CACO (Caminar / Correr)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guardar y regenerar Mi Plan IA'));
      await tester.pumpAndSettle();

      final workspace = await repo.loadOnboardingWorkspace();
      expect(workspace, isA<Ok>());
      final cfg = (workspace as Ok).value.summary.profile.weeklyCustomConfig;
      expect(
        cfg.customRulesNote,
        'Todos los días un poco de pierna y glúteo como rehabilitación de rodilla.',
      );
      expect(cfg.days['mon']?.muscleGroups, ['arms', 'shoulders', 'chest']);
      expect(cfg.days['mon']?.runType, 'caco');
    },
  );

  testWidgets(
    'WeeklyCustomizationScreen permite Todo (Cuerpo completo) diario o dividido',
    (tester) async {
      final repo = FakeAthleteRepository();
      await tester.pumpWidget(
        Provider<AthleteRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const WeeklyCustomizationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Todo diario (L–D)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Todo diario (L–D)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guardar y regenerar Mi Plan IA'));
      await tester.pumpAndSettle();

      final workspace = await repo.loadOnboardingWorkspace();
      expect(workspace, isA<Ok>());
      final cfg = (workspace as Ok).value.summary.profile.weeklyCustomConfig;
      for (final day in const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']) {
        expect(cfg.days[day]?.muscleGroups, ['full_body']);
      }
    },
  );
}
