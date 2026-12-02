import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kallpa_train/domain/models/training_plan.dart';
import 'package:kallpa_train/ui/core/themes/app_theme.dart';
import 'package:kallpa_train/ui/plan/view_models/plan_view_model.dart';
import 'package:kallpa_train/ui/plan/widgets/workout_session_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  testWidgets(
    'WorkoutSessionScreen steps through sets and exercises to completion summary',
    (tester) async {
      SessionFeedbackInput? submitted;

      const session = TrainingSession(
        id: 'sess-1',
        planId: 'plan-1',
        weekNumber: 1,
        weekday: 'mon',
        dayOrder: 0,
        sessionType: 'strength',
        title: 'Lunes · Fuerza Tren Superior',
        objective: 'Control escapular y empuje limpio.',
        estimatedMinutes: 45,
        targetRpe: 7,
        status: 'planned',
        items: [
          TrainingSessionItem(
            id: 'item-1',
            orderIndex: 0,
            blockType: 'ramp',
            sets: 1,
            prescription: '8 reps por lado',
            restSeconds: 30,
            exercise: PlanExerciseRef(
              id: 'ex-1',
              slug: 'thread-the-needle-thoracic',
              name: 'Thread the Needle Torácico',
              progressionLevel: 1,
              trackingType: 'reps',
              isUnilateral: true,
              primaryMuscles: ['columna torácica'],
              cues: 'Rota el pecho mirando la mano',
            ),
          ),
          TrainingSessionItem(
            id: 'item-2',
            orderIndex: 1,
            blockType: 'main',
            sets: 2,
            prescription: '1-2 km (22 min) trote muy suave Z2 · retomo gradual',
            restSeconds: 45,
            exercise: PlanExerciseRef(
              id: 'ex-2',
              slug: 'pushup-standard',
              name: 'Flexiones Clásicas',
              progressionLevel: 2,
              trackingType: 'reps',
              isUnilateral: false,
              primaryMuscles: ['pectoral mayor'],
            ),
          ),
        ],
      );

      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WorkoutSessionScreen(
            session: session,
            onSubmitFeedback: (input) async {
              submitted = input;
            },
          ),
        ),
      );

      expect(find.text('Ejercicio 1 de 2 · 00:00'), findsOneWidget);
      expect(find.text('Thread the Needle Torácico'), findsWidgets);
      expect(find.text('Completar serie 1/1'), findsOneWidget);

      // Completar la única serie del ejercicio 1 -> avanza al ejercicio 2 y activa descanso
      await tester.tap(find.text('Completar serie 1/1'));
      await tester.pump();

      expect(find.textContaining('Ejercicio 2 de 2'), findsOneWidget);
      expect(find.text('Flexiones Clásicas'), findsWidgets);
      expect(find.textContaining('Descanso:'), findsOneWidget);

      // Saltar descanso y completar las 2 series del ejercicio 2
      await tester.tap(find.text('Saltar'));
      await tester.pump();
      expect(find.textContaining('Descanso:'), findsNothing);

      await tester.tap(find.text('Completar serie 1/2'));
      await tester.pump();
      expect(find.text('Completar serie 2/2'), findsOneWidget);

      await tester.tap(find.text('Completar serie 2/2'));
      await tester.pump();

      // Pantalla de resumen final
      expect(find.text('¡Buen trabajo!'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('2/2'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Guardar y completar sesión'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar y completar sesión'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.sessionId, 'sess-1');
      expect(submitted!.status, 'completed');
      expect(submitted!.rpe, 7);
    },
  );
}
