import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../config/api_config.dart';
import '../../../data/repositories/athlete_repository.dart';
import '../../../domain/models/training_plan.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/inline_error_banner.dart';
import '../../coach/widgets/coach_screen.dart';
import '../view_models/plan_view_model.dart';
import 'exercise_library_screen.dart';
import 'workout_session_screen.dart';

const _weekdays = <({String code, String short})>[
  (code: 'mon', short: 'L'),
  (code: 'tue', short: 'M'),
  (code: 'wed', short: 'X'),
  (code: 'thu', short: 'J'),
  (code: 'fri', short: 'V'),
  (code: 'sat', short: 'S'),
  (code: 'sun', short: 'D'),
];

const _weekdayFullLabels = <String, String>{
  'mon': 'Lunes',
  'tue': 'Martes',
  'wed': 'Miércoles',
  'thu': 'Jueves',
  'fri': 'Viernes',
  'sat': 'Sábado',
  'sun': 'Domingo',
};

/// Pantalla "Mi Plan": resumen del coach IA, macro-fases, sesiones L-D y feedback RPE/dolor.
class PlanScreen extends StatefulWidget {
  const PlanScreen({
    super.key,
    this.viewModel,
    this.embedded = false,
    this.onOpenMap,
  });

  final PlanViewModel? viewModel;
  final bool embedded;
  final VoidCallback? onOpenMap;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final PlanViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        PlanViewModel(athleteRepository: context.read<AthleteRepository>());
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _startGuidedSession(
    TrainingSession session, {
    int initialIndex = 0,
  }) async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WorkoutSessionScreen(
          session: session,
          initialExerciseIndex: initialIndex,
          onSubmitFeedback: (input) => _viewModel.submitFeedback.execute(input),
        ),
      ),
    );
    if (completed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sesión guardada · Mapa Muscular actualizado'),
          action: SnackBarAction(
            label: 'Ver %',
            onPressed: () {
              if (!mounted) return;
              if (widget.onOpenMap != null) {
                widget.onOpenMap!();
              } else {
                context.push(Routes.bodyProgress);
              }
            },
          ),
        ),
      );
    }
  }

  Future<void> _openFeedbackSheet(TrainingSession session) async {
    final result = await showModalBottomSheet<SessionFeedbackInput>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SessionFeedbackSheet(session: session),
    );
    if (result != null && mounted) {
      await _viewModel.submitFeedback.execute(result);
      if (mounted && result.status == 'completed') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Avance muscular actualizado en tu Mapa Muscular'),
            action: SnackBarAction(
              label: 'Ver %',
              onPressed: () {
                if (!mounted) return;
                if (widget.onOpenMap != null) {
                  widget.onOpenMap!();
                } else {
                  context.push(Routes.bodyProgress);
                }
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _openCustomization() async {
    final updated = await context.push<bool>(Routes.weeklyCustomization);
    if (updated == true && mounted) {
      await _viewModel.loadPlan.execute();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        _viewModel.loadPlan,
        _viewModel.generatePlan,
        _viewModel.advanceNextWeek,
        _viewModel.submitFeedback,
      ]),
      builder: (context, _) {
        final plan = _viewModel.plan;
        final isBusy = _viewModel.loadPlan.running ||
            _viewModel.generatePlan.running ||
            _viewModel.advanceNextWeek.running;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            backgroundColor: AppColors.canvas,
            surfaceTintColor: Colors.transparent,
            title: const Text('Mi Plan IA'),
            actions: [
              if (!widget.embedded)
                IconButton(
                  tooltip: 'Mapa muscular',
                  onPressed: () => context.push(Routes.bodyProgress),
                  icon: const Icon(Icons.accessibility_new, color: AppColors.primaryText),
                ),
              IconButton(
                tooltip: 'Coach IA',
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => const CoachScreen()),
                ),
                icon: const Icon(Icons.forum_outlined, color: AppColors.primaryText),
              ),
              IconButton(
                tooltip: 'Biblioteca de ejercicios',
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const ExerciseLibraryScreen(),
                  ),
                ),
                icon: const Icon(Icons.menu_book_rounded, color: AppColors.textPrimary),
              ),
              IconButton(
                tooltip: 'Personalizar semana',
                onPressed: isBusy ? null : _openCustomization,
                icon: const Icon(Icons.tune, color: AppColors.textPrimary),
              ),
              if (plan != null)
                TextButton.icon(
                  onPressed: isBusy ? null : _viewModel.generatePlan.execute,
                  icon: const Icon(Icons.auto_awesome, size: 18, color: AppColors.primaryText),
                  label: const Text(
                    'Regenerar',
                    style: TextStyle(color: AppColors.primaryText),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _viewModel.loadPlan.execute,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxl,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_viewModel.errorMessage != null) ...[
                            InlineErrorBanner(message: _viewModel.errorMessage!),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (isBusy && plan == null)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 64),
                              child: Center(
                                child: CircularProgressIndicator(color: AppColors.primary),
                              ),
                            )
                          else if (plan == null)
                            _EmptyPlanState(
                              isGenerating: _viewModel.generatePlan.running,
                              onGenerate: _viewModel.generatePlan.execute,
                            )
                          else ...[
                            if (plan.safetyBanner != null) ...[
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.warningSurface,
                                  borderRadius: BorderRadius.circular(AppRadius.card),
                                  border: Border.all(color: AppColors.warning),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.shield_outlined,
                                      color: AppColors.warning,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        plan.safetyBanner!,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            _CoachSummaryCard(plan: plan),
                            const SizedBox(height: AppSpacing.lg),

                            if (plan.macroPhases.isNotEmpty) ...[
                              Text('Hoja de ruta', style: textTheme.titleMedium),
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(
                                height: 112,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: plan.macroPhases.length,
                                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                                  itemBuilder: (context, index) => _MacroPhaseChip(
                                    phase: plan.macroPhases[index],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],

                            Builder(
                              builder: (context) {
                                final currentWeek = plan.sessions
                                    .map((s) => s.weekNumber)
                                    .fold<int>(1, (a, b) => a > b ? a : b);
                                final hasCompleted = plan.sessions.any(
                                  (s) => s.status == 'completed',
                                );
                                return Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Semana $currentWeek · Tu agenda L–D',
                                        style: textTheme.titleMedium,
                                      ),
                                    ),
                                    if (hasCompleted)
                                      TextButton.icon(
                                        onPressed: isBusy
                                            ? null
                                            : _viewModel.advanceNextWeek.execute,
                                        icon: const Icon(
                                          Icons.trending_up_rounded,
                                          size: 18,
                                        ),
                                        label: Text('Semana ${currentWeek + 1}'),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _WeekdayStrip(
                              plan: plan,
                              selectedWeekday: _viewModel.selectedWeekday,
                              onSelect: _viewModel.selectWeekday,
                            ),
                            const SizedBox(height: AppSpacing.md),

                            if (_viewModel.selectedSession != null)
                              _SessionDetailCard(
                                session: _viewModel.selectedSession!,
                                isSubmitting: _viewModel.submitFeedback.running,
                                onStartSession: ({int initialIndex = 0}) =>
                                    _startGuidedSession(
                                  _viewModel.selectedSession!,
                                  initialIndex: initialIndex,
                                ),
                                onFeedbackTap: () =>
                                    _openFeedbackSheet(_viewModel.selectedSession!),
                              )
                            else
                              _RestDayCard(
                                weekday: _weekdayFullLabels[_viewModel.selectedWeekday] ??
                                    _viewModel.selectedWeekday,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyPlanState extends StatelessWidget {
  const _EmptyPlanState({
    required this.isGenerating,
    required this.onGenerate,
  });

  final bool isGenerating;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, color: AppColors.primaryText, size: 32),
          const SizedBox(height: AppSpacing.md),
          Text('Diseñemos tu primer microciclo', style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'El agente IA tomará tu agenda L–D, molestias articulares, equipo y notas para estructurar tu Semana 1 con guardrails.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isGenerating ? null : onGenerate,
              icon: isGenerating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                    )
                  : const Icon(Icons.bolt),
              label: Text(isGenerating ? 'Generando plan...' : 'Generar mi plan inicial'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachSummaryCard extends StatelessWidget {
  const _CoachSummaryCard({required this.plan});

  final TrainingPlan plan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
                ),
                child: Text(
                  'v${plan.version} · ${plan.generationMode == 'gemini' ? 'Gemini Coach' : 'Plan Base IA'}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${plan.sessions.length} sesiones',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(plan.title, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(plan.coachSummary, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Foco semanal: ${plan.weeklyFocus}',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MacroPhaseChip extends StatelessWidget {
  const _MacroPhaseChip({required this.phase});

  final MacroPhase phase;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            phase.weeks,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            phase.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            phase.focus,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _WeekdayStrip extends StatelessWidget {
  const _WeekdayStrip({
    required this.plan,
    required this.selectedWeekday,
    required this.onSelect,
  });

  final TrainingPlan plan;
  final String selectedWeekday;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _weekdays.map((day) {
        final session = plan.sessions.where((s) => s.weekday == day.code).firstOrNull;
        final isSelected = selectedWeekday == day.code;
        final isCompleted = session?.status == 'completed';
        final hasSession = session != null;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onSelect(day.code),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      day.short,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isSelected ? AppColors.primaryText : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Icon(
                      isCompleted
                          ? Icons.check_circle
                          : hasSession
                              ? Icons.circle
                              : Icons.remove,
                      size: 10,
                      color: isCompleted
                          ? AppColors.success
                          : hasSession
                              ? AppColors.primaryText
                              : AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _RestDayCard extends StatelessWidget {
  const _RestDayCard({required this.weekday});

  final String weekday;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$weekday · Recuperación activa', style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Día libre programado para asimilar carga, priorizar sueño (7–9 h) y movilidad suave sin impacto.',
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _SessionDetailCard extends StatelessWidget {
  const _SessionDetailCard({
    required this.session,
    required this.isSubmitting,
    required this.onStartSession,
    required this.onFeedbackTap,
  });

  final TrainingSession session;
  final bool isSubmitting;
  final void Function({int initialIndex}) onStartSession;
  final VoidCallback onFeedbackTap;

  static String _nextIntensityText(String? choice) {
    return switch (choice) {
      'increase' => ' · Próx: Subir exigencia',
      'reduce' => ' · Próx: Bajar exigencia',
      'maintain' => ' · Próx: Mantener',
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isCompleted = session.status == 'completed';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isCompleted ? AppColors.success.withValues(alpha: 0.6) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(session.title, style: textTheme.headlineSmall),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.cardHigh,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'RPE ${session.targetRpe} · ${session.estimatedMinutes} min',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(session.objective, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),

          if (session.items.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSubmitting ? null : () => onStartSession(),
                icon: Icon(
                  isCompleted ? Icons.replay_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(
                  isCompleted
                      ? 'Repetir sesión guiada (${session.items.length} ejercicios)'
                      : 'Iniciar sesión guiada (${session.items.length} ejercicios)',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          if (session.status != 'planned') ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                session.status == 'completed'
                    ? 'Sesión completada · RPE ${session.athleteRpe ?? '-'} · Dolor ${session.athletePainLevel ?? 0}/10${_nextIntensityText(session.athleteNextIntensity)}'
                    : 'Sesión omitida · Dolor ${session.athletePainLevel ?? 0}/10${_nextIntensityText(session.athleteNextIntensity)}',
                style: textTheme.bodySmall?.copyWith(color: AppColors.success),
              ),
            ),
          ],

          ...session.items.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: isSubmitting
                    ? null
                    : () => onStartSession(initialIndex: entry.key),
                child: _ExerciseItemTile(item: entry.value),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isSubmitting ? null : onFeedbackTap,
              icon: Icon(isCompleted ? Icons.edit_note : Icons.check_circle_outline),
              label: Text(
                isCompleted ? 'Actualizar sensaciones' : 'Registrar sensaciones post-sesión',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseItemTile extends StatelessWidget {
  const _ExerciseItemTile({required this.item});

  final TrainingSessionItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final exercise = item.exercise;
    final mediaPath = exercise?.mediaPath;
    final fullMediaUrl =
        (mediaPath != null && mediaPath.isNotEmpty) ? '${ApiConfig.baseUrl}$mediaPath' : null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.cardHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.blockType.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              if (exercise?.variantLabel != null)
                Text(
                  'Nv ${exercise!.progressionLevel} · ${exercise.variantLabel}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              if (exercise?.rehabilitation == true)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    exercise!.rehabilitationPhase != null
                        ? 'Rehab F${exercise.rehabilitationPhase}'
                        : 'Rehab · Bajo impacto',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(exercise?.name ?? 'Ejercicio guiado', style: textTheme.titleSmall),
          if (exercise != null &&
              (exercise.primaryMuscles.isNotEmpty ||
                  exercise.muscleGroup != null)) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (exercise.primaryMuscles.isNotEmpty)
                  _MuscleTag(
                    label:
                        'Fortalece: ${exercise.primaryMuscles.join(', ')}${exercise.emphasisRegion != null ? ' (${exercise.emphasisRegion})' : ''}',
                    isPrimary: true,
                  ),
                if (exercise.secondaryMuscles.isNotEmpty)
                  _MuscleTag(
                    label: 'Sec: ${exercise.secondaryMuscles.join(', ')}',
                    isPrimary: false,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 4),
          Text(
            '${item.sets} series · ${item.prescription}${item.restSeconds > 0 ? ' · Descanso ${item.restSeconds}s' : ''}',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          if (fullMediaUrl != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 175,
                width: double.infinity,
                color: AppColors.mediaStage,
                child: Transform.scale(
                  scale: 1.36,
                  alignment: const Alignment(0, -0.02),
                  child: Image.network(
                    fullMediaUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
          if ((exercise?.description ?? exercise?.cues) != null &&
              (exercise?.description ?? exercise?.cues)!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.cardLow,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cómo se hace: ${exercise!.description ?? exercise.cues!}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  if (exercise.description != null &&
                      exercise.cues != null &&
                      exercise.cues!.isNotEmpty &&
                      exercise.cues!.trim() != exercise.description!.trim()) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Clave: ${exercise.cues!}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryText,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (item.coachNote != null && item.coachNote!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Técnica: ${item.coachNote!}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
          if (item.safetyGuardrail != null && item.safetyGuardrail!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Guardrail: ${item.safetyGuardrail!}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.warning),
            ),
          ],
        ],
      ),
    );
  }
}

class _MuscleTag extends StatelessWidget {
  const _MuscleTag({
    required this.label,
    required this.isPrimary,
  });

  final String label;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isPrimary
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.cardHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isPrimary
              ? AppColors.primary.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
          color: isPrimary ? AppColors.primaryText : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _SessionFeedbackSheet extends StatefulWidget {
  const _SessionFeedbackSheet({required this.session});

  final TrainingSession session;

  @override
  State<_SessionFeedbackSheet> createState() => _SessionFeedbackSheetState();
}

class _SessionFeedbackSheetState extends State<_SessionFeedbackSheet> {
  late String _status =
      widget.session.status == 'skipped' ? 'skipped' : 'completed';
  late double _rpe = (widget.session.athleteRpe ?? widget.session.targetRpe).toDouble();
  late double _pain = (widget.session.athletePainLevel ?? 0).toDouble();
  late String _nextIntensity = widget.session.athleteNextIntensity ?? 'maintain';
  late final TextEditingController _notesController = TextEditingController(
    text: widget.session.athleteNotes ?? '',
  );

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Check-in de sesión',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Tu feedback alimentará el ajuste semanal automático de carga.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'completed', label: Text('Completada')),
                ButtonSegment(value: 'skipped', label: Text('Omitida')),
              ],
              selected: {_status},
              onSelectionChanged: (val) => setState(() => _status = val.first),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Esfuerzo percibido (RPE): ${_rpe.round()}/10'),
            Slider(
              min: 1,
              max: 10,
              divisions: 9,
              value: _rpe,
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _rpe = v),
            ),
            Text('Dolor articular post-sesión: ${_pain.round()}/10'),
            Slider(
              min: 0,
              max: 10,
              divisions: 10,
              value: _pain,
              activeColor: _pain >= 3 ? AppColors.warning : AppColors.success,
              onChanged: (v) => setState(() => _pain = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Para futuros entrenamientos, quieres:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'reduce', label: Text('Reducir')),
                ButtonSegment(value: 'maintain', label: Text('Mantener')),
                ButtonSegment(value: 'increase', label: Text('Subir')),
              ],
              selected: {_nextIntensity},
              onSelectionChanged: (val) => setState(() => _nextIntensity = val.first),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notas para tu coach IA (opcional)',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop<SessionFeedbackInput>((
                    sessionId: widget.session.id,
                    status: _status,
                    rpe: _status == 'completed' ? _rpe.round() : null,
                    painLevel: _pain.round(),
                    nextIntensity: _nextIntensity,
                    notes: _notesController.text.trim().isEmpty
                        ? null
                        : _notesController.text.trim(),
                    setLogs: null,
                  ));
                },
                child: const Text('Guardar check-in'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
