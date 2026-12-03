import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/ui/coach/widgets/coach_screen.dart';
import 'package:kallpa_train/ui/core/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_athlete_repository.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'CoachScreen displays weekly review and sends chat message to coach_chat',
    (tester) async {
      final repo = FakeAthleteRepository();

      await tester.pumpWidget(
        Provider<AthleteRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const CoachScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resumen semanal IA'), findsOneWidget);
      expect(find.text('Buen progreso esta semana.'), findsOneWidget);

      await tester.tap(find.text('¿Cómo voy esta semana?'));
      await tester.pumpAndSettle();

      expect(
        find.text('Respuesta IA para: ¿Cómo voy esta semana?'),
        findsOneWidget,
      );
    },
  );
}
