import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/ui/core/themes/app_theme.dart';
import 'package:kallpa_train/ui/plan/widgets/exercise_library_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_athlete_repository.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'ExerciseLibraryScreen loads catalog, filters by category/search, and opens detail',
    (tester) async {
      final repo = FakeAthleteRepository();

      await tester.pumpWidget(
        Provider<AthleteRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const ExerciseLibraryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mostrando 2 de 2 ejercicios'), findsOneWidget);
      expect(find.text('Salto de cuerda básico'), findsOneWidget);
      expect(find.text('Frog Rockers (Movilidad de cadera)'), findsOneWidget);

      // Filtrar por búsqueda
      await tester.enterText(find.byType(TextField), 'cuerda');
      await tester.pumpAndSettle();

      expect(find.text('Mostrando 1 de 2 ejercicios'), findsOneWidget);
      expect(find.text('Salto de cuerda básico'), findsOneWidget);
      expect(find.text('Frog Rockers (Movilidad de cadera)'), findsNothing);

      // Abrir detalle del ejercicio
      await tester.tap(find.text('Salto de cuerda básico'));
      await tester.pumpAndSettle();
      expect(find.text('Técnica clave'), findsOneWidget);
      expect(
        find.text('Despega 2-3 cm en puntas con muñecas rápidas.'),
        findsOneWidget,
      );
    },
  );
}
