import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/ui/core/themes/app_theme.dart';
import 'package:kallpa_train/ui/plan/view_models/plan_view_model.dart';
import 'package:kallpa_train/ui/plan/widgets/plan_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fake_athlete_repository.dart';

void main() {
  testWidgets(
    'PlanScreen genera plan inicial, muestra alerta PAR-Q y registra check-in RPE/dolor',
    (tester) async {
      final repo = FakeAthleteRepository(
        initialProfile: const UserProfile(
          id: 'prof-parq',
          userId: '11111111-1111-1111-1111-111111111111',
          onboardingStep: 6,
          medicalClearanceRequired: true,
          onboardingCompleted: true,
        ),
      );
      final viewModel = PlanViewModel(athleteRepository: repo);

      await tester.pumpWidget(
        Provider.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: PlanScreen(viewModel: viewModel),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Generar mi plan inicial'), findsOneWidget);

      await tester.tap(find.text('Generar mi plan inicial'));
      await tester.pumpAndSettle();

      expect(find.text('Plan Inicial · Rendimiento Híbrido'), findsOneWidget);
      expect(find.textContaining('Aviso PAR-Q activo'), findsOneWidget);
      expect(find.text('Lunes · Fuerza y Estabilidad'), findsOneWidget);
      expect(find.text('Clamshell acostado (base)'), findsOneWidget);
      expect(find.textContaining('Fortalece: glúteo medio'), findsOneWidget);

      // Cambiar a día sin sesión y confirmar recuperación activa.
      await tester.scrollUntilVisible(
        find.text('D'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('D'));
      await tester.pumpAndSettle();
      expect(find.text('Domingo · Recuperación activa'), findsOneWidget);

      // Volver al lunes y abrir check-in de sensaciones.
      await tester.scrollUntilVisible(
        find.text('L'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('L'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Registrar sensaciones post-sesión'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar sensaciones post-sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Check-in de sesión'), findsOneWidget);
      await tester.tap(find.text('Subir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar check-in'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Próx: Subir exigencia'), findsOneWidget);
      viewModel.dispose();
    },
  );
}
