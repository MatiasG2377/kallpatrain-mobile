import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/ui/core/themes/app_theme.dart';
import 'package:kallpa_train/ui/plan/widgets/body_progress_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_athlete_repository.dart';

void main() {
  testWidgets(
    'BodyProgressScreen muestra mapa corporal con % realista y zonas en 0% sin entrenar',
    (tester) async {
      final repo = FakeAthleteRepository(
        initialProfile: const UserProfile(
          id: 'prof-body',
          userId: '11111111-1111-1111-1111-111111111111',
          onboardingStep: 6,
          onboardingCompleted: true,
        ),
      );
      await repo.generatePlan();
      await repo.submitSessionFeedback(
        'sess-mon-1',
        status: 'completed',
        rpe: 7,
        painLevel: 0,
        nextIntensity: 'increase',
      );

      await tester.pumpWidget(
        Provider<AthleteRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const BodyProgressScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mapa Muscular'), findsOneWidget);
      expect(find.text('Nivel 1 · Despertando'), findsOneWidget);
      expect(find.text('Glúteos 4%'), findsOneWidget);
      expect(find.text('Piernas 0%'), findsOneWidget);
      expect(find.text('3.5%'), findsOneWidget);
    },
  );
}
