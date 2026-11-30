import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/models/auth_session.dart';
import '../../../domain/models/onboarding_summary.dart';
import '../../../domain/models/training_plan.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/inline_error_banner.dart';
import '../../onboarding/widgets/onboarding_labels.dart';
import '../view_models/home_view_model.dart';

/// Pantalla principal post-onboarding enfocada en perfil híbrido y evolución real.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    this.viewModel,
  });

  final AuthSession session;
  final HomeViewModel? viewModel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        HomeViewModel(
          athleteRepository: context.read<AthleteRepository>(),
          authRepository: context.read<AuthRepository>(),
        );
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _openEditProfile() async {
    final updated = await context.push<bool>(Routes.profileEdit);
    if (updated == true && mounted) {
      await _viewModel.loadEvolution.execute();
    }
  }

  Future<void> _openPlan() async {
    await context.push<void>(Routes.plan);
    if (mounted) {
      await _viewModel.loadEvolution.execute();
    }
  }

  Future<void> _openCustomizeWeek() async {
    await context.push<bool>(Routes.weeklyCustomization);
    if (mounted) {
      await _viewModel.loadEvolution.execute();
    }
  }

  Future<void> _openBodyProgress() async {
    await context.push<void>(Routes.bodyProgress);
    if (mounted) {
      await _viewModel.loadEvolution.execute();
    }
  }

  Future<void> _openLogEntrySheet() async {
    final result = await showModalBottomSheet<NewEvolutionEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _LogProgressSheet(),
    );

    if (result != null && mounted) {
      await _viewModel.logEntry.execute(result);
    }
  }

  Future<void> _openLimitationUpdateDialog(UserLimitation limitation) async {
    final result = await showDialog<LimitationEvolutionUpdate>(
      context: context,
      builder: (_) => _UpdateLimitationDialog(limitation: limitation),
    );
    if (result != null && mounted) {
      await _viewModel.updateLimitation.execute(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final user = widget.session.user;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        _viewModel.loadEvolution,
        _viewModel.logEntry,
        _viewModel.updateLimitation,
      ]),
      builder: (context, _) {
        final evo = _viewModel.evolution;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _viewModel.loadEvolution.execute,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.md,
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const BrandMark(size: 28),
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Mi Plan IA',
                                    onPressed: _openPlan,
                                    constraints: const BoxConstraints(
                                      minWidth: AppSpacing.minTouchTarget,
                                      minHeight: AppSpacing.minTouchTarget,
                                    ),
                                    icon: const Icon(
                                      Icons.calendar_month_outlined,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Editar mi perfil',
                                    onPressed: _openEditProfile,
                                    constraints: const BoxConstraints(
                                      minWidth: AppSpacing.minTouchTarget,
                                      minHeight: AppSpacing.minTouchTarget,
                                    ),
                                    icon: const Icon(
                                      Icons.tune,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Cerrar sesión',
                                    onPressed: _viewModel.authRepository.logout,
                                    constraints: const BoxConstraints(
                                      minWidth: AppSpacing.minTouchTarget,
                                      minHeight: AppSpacing.minTouchTarget,
                                    ),
                                    icon: const Icon(
                                      Icons.logout,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            user.fullName?.isNotEmpty == true
                                ? 'Hola, ${user.fullName}'
                                : 'Tu perfil híbrido',
                            style: textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Seguimiento de tus marcas y bienestar para calibrar tus próximas rutinas.',
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          if (_viewModel.errorMessage != null) ...[
                            InlineErrorBanner(message: _viewModel.errorMessage!),
                            const SizedBox(height: AppSpacing.md),
                          ],

                          if (_viewModel.loadEvolution.running && evo == null)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: CircularProgressIndicator(color: AppColors.primary),
                              ),
                            )
                          else if (evo != null) ...[
                            if (evo.profile.medicalClearanceRequired) ...[
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2B2112),
                                  borderRadius: BorderRadius.circular(AppRadius.card),
                                  border: Border.all(color: AppColors.warning),
                                ),
                                child: Text(
                                  'Aviso de seguridad activo: recuerda validar tu aptitud médica antes de esfuerzos máximos.',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                            _PlanHeroCard(
                              plan: _viewModel.currentPlan,
                              onOpenPlan: _openPlan,
                              onCustomizeWeek: _openCustomizeWeek,
                            ),
                            if (_viewModel.bodyProgress != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              _BodyProgressShortcutCard(
                                progress: _viewModel.bodyProgress!,
                                onTap: _openBodyProgress,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            _ProfileOverviewCard(
                              evolution: evo,
                              onEdit: _openEditProfile,
                            ),
                            if (evo.raceEvents.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              _SeasonRacesCard(races: evo.raceEvents),
                            ],
                            const SizedBox(height: AppSpacing.xl),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Tu evolución', style: textTheme.headlineSmall),
                                TextButton.icon(
                                  onPressed: _viewModel.logEntry.running
                                      ? null
                                      : _openLogEntrySheet,
                                  icon: const Icon(
                                    Icons.add,
                                    size: 18,
                                    color: AppColors.primaryText,
                                  ),
                                  label: const Text(
                                    'Registrar avance',
                                    style: TextStyle(color: AppColors.primaryText),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (evo.metricSeries.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.cardLow,
                                  borderRadius: BorderRadius.circular(AppRadius.card),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  'Todavía no has registrado avances. Agrega tu peso, tiempo en 5K o marcas semanales para ver tu progreso.',
                                  style: textTheme.bodyMedium,
                                ),
                              )
                            else
                              ...evo.metricSeries.map(
                                (series) => Padding(
                                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  child: _EvolutionSeriesCard(series: series),
                                ),
                              ),

                            const SizedBox(height: AppSpacing.xl),
                            Text('Cuidado articular', style: textTheme.headlineSmall),
                            const SizedBox(height: AppSpacing.sm),
                            if (evo.limitations.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.cardLow,
                                  borderRadius: BorderRadius.circular(AppRadius.card),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  'Sin molestias activas reportadas. Puedes añadir una en "Editar mi perfil" si aparece alguna.',
                                  style: textTheme.bodyMedium,
                                ),
                              )
                            else
                              ...evo.limitations.map(
                                (lim) => Padding(
                                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  child: _LimitationHistoryCard(
                                    limitation: lim,
                                    onUpdate: () => _openLimitationUpdateDialog(lim),
                                  ),
                                ),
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

class _PlanHeroCard extends StatelessWidget {
  const _PlanHeroCard({
    required this.plan,
    required this.onOpenPlan,
    required this.onCustomizeWeek,
  });

  final TrainingPlan? plan;
  final VoidCallback onOpenPlan;
  final VoidCallback onCustomizeWeek;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasPlan = plan != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardHigh,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.primaryText, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasPlan ? 'Tu Plan Semanal IA · v${plan!.version}' : 'Tu Plan Inicial IA',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              if (hasPlan && plan!.needsMedicalClearance)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'PAR-Q',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warning,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasPlan ? plan!.title : 'Activa tu microciclo Semana 1',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            hasPlan
                ? '${plan!.sessions.length} sesiones L–D · ${plan!.weeklyFocus}'
                : 'Genera tu plan adaptado a tus días, lesiones y equipo para empezar.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onOpenPlan,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(hasPlan ? 'Abrir Mi Plan' : 'Generar Mi Plan'),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onCustomizeWeek,
              icon: const Icon(Icons.tune, size: 18),
              label: const Text('Personalizar splits y reglas IA'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyProgressShortcutCard extends StatelessWidget {
  const _BodyProgressShortcutCard({
    required this.progress,
    required this.onTap,
  });

  final BodyProgressSummary progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardLow,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.accessibility_new, color: AppColors.primaryText),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mapa Muscular · ${progress.levelLabel}',
                    style: textTheme.titleSmall,
                  ),
                  Text(
                    'Balance global ${progress.overallScorePct.toStringAsFixed(0)}% · Ver progreso por grupo',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _ProfileOverviewCard extends StatelessWidget {
  const _ProfileOverviewCard({
    required this.evolution,
    required this.onEdit,
  });

  final AthleteEvolutionSummary evolution;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = evolution.profile;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Text(
                  OnboardingLabels.goalTitle(p.primaryGoal),
                  style: textTheme.titleMedium?.copyWith(color: AppColors.primaryText),
                ),
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  minimumSize: const Size(0, AppSpacing.minTouchTarget),
                ),
                child: const Text('Ajustar'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            p.strengthWeekdays.isNotEmpty || p.runningWeekdays.isNotEmpty
                ? 'Fuerza: ${OnboardingLabels.formatWeekdays(p.strengthWeekdays)}\n'
                    'Running: ${OnboardingLabels.formatWeekdays(p.runningWeekdays)}'
                : '${p.strengthDaysPerWeek ?? 0} días fuerza · ${p.runningDaysPerWeek ?? 0} días running'
                    '${p.sessionDurationMinutes != null ? ' · ${p.sessionDurationMinutes} min/sesión' : ''}',
            style: textTheme.bodyLarge?.copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Fuerza: ${OnboardingLabels.experienceTitle(p.strengthExperience)} · '
            'Running: ${OnboardingLabels.experienceTitle(p.runningExperience)} · '
            'Lugar: ${OnboardingLabels.locationTitle(p.trainingLocation)}',
            style: textTheme.bodyMedium?.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SeasonRacesCard extends StatelessWidget {
  const _SeasonRacesCard({required this.races});

  final List<RaceEvent> races;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Temporada de carreras', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ...races.map((race) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '[${race.priority}] ${race.eventName?.isNotEmpty == true ? race.eventName! : OnboardingLabels.raceTitle(race.distance)}'
                '${race.eventDate != null ? ' · ${OnboardingLabels.formatDateShort(race.eventDate!)}' : ''}',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _EvolutionSeriesCard extends StatelessWidget {
  const _EvolutionSeriesCard({required this.series});

  final MetricEvolutionSeries series;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = OnboardingLabels.metrics[series.metricType];
    final latestText = OnboardingLabels.formatMetricValue(
      series.metricType,
      series.latestValue,
      series.unit,
    );
    final baselineText = OnboardingLabels.formatMetricValue(
      series.metricType,
      series.baselineValue,
      series.unit,
    );

    final hasDelta = series.count > 1 && series.delta.abs() > 0.001;
    final deltaPrefix = series.delta > 0 ? '+' : '-';
    final absDeltaText = OnboardingLabels.formatMetricValue(
      series.metricType,
      series.delta.abs(),
      series.unit,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Text(
                  meta?.label ?? series.metricType,
                  style: textTheme.titleMedium,
                ),
              ),
              Text(
                latestText,
                style: textTheme.headlineSmall?.copyWith(color: AppColors.primaryText),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                series.count == 1
                    ? 'Línea base inicial'
                    : 'Inicio: $baselineText · ${series.count} registros',
                style: textTheme.bodyMedium?.copyWith(fontSize: 12.5),
              ),
              if (hasDelta)
                Text(
                  '$deltaPrefix$absDeltaText',
                  style: textTheme.labelMedium?.copyWith(
                    color: _deltaColor(meta?.lowerIsBetter ?? false, series.delta),
                  ),
                ),
            ],
          ),
          if (series.points.length > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            _MiniTrendBars(points: series.points),
          ],
        ],
      ),
    );
  }

  Color _deltaColor(bool lowerIsBetter, double delta) {
    final improved = lowerIsBetter ? delta < 0 : delta > 0;
    return improved ? AppColors.success : AppColors.secondary;
  }
}

class _MiniTrendBars extends StatelessWidget {
  const _MiniTrendBars({required this.points});

  final List<AthleteMetric> points;

  @override
  Widget build(BuildContext context) {
    final recent = points.length > 8 ? points.sublist(points.length - 8) : points;
    final values = recent.map((e) => e.value).toList();
    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final span = (maxVal - minVal).abs();

    return SizedBox(
      height: 28,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(recent.length, (i) {
          final normalized = span == 0 ? 0.65 : 0.25 + 0.75 * ((recent[i].value - minVal) / span);
          final isLatest = i == recent.length - 1;
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i == recent.length - 1 ? 0 : 4),
              height: 28 * normalized,
              decoration: BoxDecoration(
                color: isLatest ? AppColors.primary : AppColors.borderStrong,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _LimitationHistoryCard extends StatelessWidget {
  const _LimitationHistoryCard({
    required this.limitation,
    required this.onUpdate,
  });

  final UserLimitation limitation;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final active = limitation.isActive;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: active ? AppColors.border : AppColors.success.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(limitation.injuryTag.name, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  active
                      ? '${OnboardingLabels.severityLabel(limitation.severity)} · Dolor ${limitation.currentPainLevel}/10'
                      : 'Recuperada el ${OnboardingLabels.formatDateShort(limitation.resolvedAt ?? limitation.reportedAt)}',
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    color: active ? AppColors.textSecondary : AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onUpdate,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryText,
              minimumSize: const Size(0, AppSpacing.minTouchTarget),
            ),
            child: Text(active ? 'Actualizar' : 'Reactivar'),
          ),
        ],
      ),
    );
  }
}

class _LogProgressSheet extends StatefulWidget {
  const _LogProgressSheet();

  @override
  State<_LogProgressSheet> createState() => _LogProgressSheetState();
}

class _LogProgressSheetState extends State<_LogProgressSheet> {
  final _valueController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedType = 'weight_kg';

  static const _options = <String, ({String label, String unit, String hint})>{
    'weight_kg': (label: 'Peso corporal (kg)', unit: 'kg', hint: 'Ej. 71.8'),
    'weekly_run_km': (label: 'Distancia semanal (km)', unit: 'km', hint: 'Ej. 18.5'),
    'best_5k_seconds': (label: 'Tiempo en 5K (minutos)', unit: 'seconds', hint: 'Ej. 26.5'),
    'resting_hr': (label: 'Pulso en reposo (ppm)', unit: 'bpm', hint: 'Ej. 58'),
    'squat_1rm_kg': (label: 'Sentadilla máx. (kg)', unit: 'kg', hint: 'Ej. 85'),
    'deadlift_1rm_kg': (label: 'Peso muerto máx. (kg)', unit: 'kg', hint: 'Ej. 105'),
    'bench_1rm_kg': (label: 'Press banca máx. (kg)', unit: 'kg', hint: 'Ej. 65'),
  };

  @override
  void dispose() {
    _valueController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = double.tryParse(_valueController.text.replaceAll(',', '.').trim());
    if (parsed == null || parsed <= 0) return;

    final opt = _options[_selectedType]!;
    final finalValue = _selectedType == 'best_5k_seconds' ? parsed * 60 : parsed;
    Navigator.of(context).pop<NewEvolutionEntry>((
      metricType: _selectedType,
      value: finalValue,
      unit: opt.unit,
      notes: _notesController.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final current = _options[_selectedType]!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.lg,
        AppSpacing.pageHorizontal,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Registrar avance', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _selectedType,
            dropdownColor: AppColors.cardHigh,
            items: _options.entries
                .map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value.label)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _selectedType = value);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _valueController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: current.label,
              hintText: current.hint,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Nota opcional',
              hintText: 'Ej. Me sentí con buena energía',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _submit,
            child: const Text('Guardar registro'),
          ),
        ],
      ),
    );
  }
}

class _UpdateLimitationDialog extends StatefulWidget {
  const _UpdateLimitationDialog({required this.limitation});

  final UserLimitation limitation;

  @override
  State<_UpdateLimitationDialog> createState() => _UpdateLimitationDialogState();
}

class _UpdateLimitationDialogState extends State<_UpdateLimitationDialog> {
  late int _painLevel = widget.limitation.currentPainLevel;
  late bool _resolved = !widget.limitation.isActive;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.limitation.injuryTag.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nivel actual de molestia: $_painLevel / 10'),
          Slider(
            value: _painLevel.toDouble(),
            min: 0,
            max: 10,
            divisions: 10,
            activeColor: _painLevel >= 6 ? AppColors.danger : AppColors.primary,
            onChanged: (value) => setState(() => _painLevel = value.round()),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Marcar como recuperada'),
            value: _resolved,
            activeThumbColor: AppColors.success,
            onChanged: (value) => setState(() {
              _resolved = value;
              if (value) _painLevel = 0;
            }),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop<LimitationEvolutionUpdate>((
            id: widget.limitation.id,
            painLevel: _painLevel,
            isActive: !_resolved,
          )),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
