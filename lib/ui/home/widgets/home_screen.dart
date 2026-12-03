import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/models/auth_session.dart';
import '../../../domain/models/onboarding_summary.dart';
import '../../../domain/models/readiness.dart';
import '../../../domain/models/training_plan.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/inline_error_banner.dart';
import '../../coach/widgets/coach_screen.dart';
import '../../onboarding/widgets/onboarding_labels.dart';
import '../../plan/widgets/body_progress_screen.dart';
import '../../plan/widgets/plan_screen.dart';
import '../../plan/widgets/workout_session_screen.dart';
import '../view_models/home_view_model.dart';

const _weekdayCodes = <({String code, String short, String full})>[
  (code: 'mon', short: 'L', full: 'Lunes'),
  (code: 'tue', short: 'M', full: 'Martes'),
  (code: 'wed', short: 'X', full: 'Miércoles'),
  (code: 'thu', short: 'J', full: 'Jueves'),
  (code: 'fri', short: 'V', full: 'Viernes'),
  (code: 'sat', short: 'S', full: 'Sábado'),
  (code: 'sun', short: 'D', full: 'Domingo'),
];

String _todayWeekdayCode() {
  final idx = (DateTime.now().weekday - 1).clamp(0, 6);
  return _weekdayCodes[idx].code;
}

String _weekdayFullLabel(String code) {
  for (final item in _weekdayCodes) {
    if (item.code == code) return item.full;
  }
  return 'Hoy';
}

/// Shell y pantalla principal post-onboarding con menú inferior Hoy / Plan / Mapa / Perfil.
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
  int _selectedTab = 0;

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

  void _selectTab(int index) {
    if (_selectedTab == index) return;
    setState(() => _selectedTab = index);
    if (index == 0 || index == 3) {
      _viewModel.loadEvolution.execute();
    }
  }

  Future<void> _openEditProfile() async {
    final updated = await context.push<bool>(Routes.profileEdit);
    if (updated == true && mounted) {
      await _viewModel.loadEvolution.execute();
    }
  }

  Future<void> _openCustomizeWeek() async {
    final updated = await context.push<bool>(Routes.weeklyCustomization);
    if (updated == true && mounted) {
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
    final user = widget.session.user;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: switch (_selectedTab) {
        0 => _HomeTodayTab(
            user: user,
            viewModel: _viewModel,
            onOpenPlanTab: () => _selectTab(1),
            onOpenMapTab: () => _selectTab(2),
            onOpenProfileTab: () => _selectTab(3),
            onOpenCustomizeWeek: _openCustomizeWeek,
            onOpenLogEntry: _openLogEntrySheet,
            onOpenLimitationDialog: _openLimitationUpdateDialog,
          ),
        1 => PlanScreen(
            embedded: true,
            onOpenMap: () => _selectTab(2),
          ),
        2 => const BodyProgressScreen(embedded: true),
        _ => _ProfileHubTab(
            user: user,
            viewModel: _viewModel,
            onEditProfile: _openEditProfile,
            onOpenCustomizeWeek: _openCustomizeWeek,
            onOpenLimitationDialog: _openLimitationUpdateDialog,
          ),
      },
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.surface,
            indicatorColor: AppColors.primary.withValues(alpha: 0.16),
            surfaceTintColor: Colors.transparent,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primaryText : AppColors.textMuted,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                size: 22,
                color: selected ? AppColors.primary : AppColors.textMuted,
              );
            }),
          ),
          child: NavigationBar(
            height: 68,
            selectedIndex: _selectedTab,
            onDestinationSelected: _selectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.bolt_outlined),
                selectedIcon: Icon(Icons.bolt_rounded),
                label: 'Hoy',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Plan',
              ),
              NavigationDestination(
                icon: Icon(Icons.accessibility_new_outlined),
                selectedIcon: Icon(Icons.accessibility_new_rounded),
                label: 'Mapa',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTodayTab extends StatelessWidget {
  const _HomeTodayTab({
    required this.user,
    required this.viewModel,
    required this.onOpenPlanTab,
    required this.onOpenMapTab,
    required this.onOpenProfileTab,
    required this.onOpenCustomizeWeek,
    required this.onOpenLogEntry,
    required this.onOpenLimitationDialog,
  });

  final UserModel user;
  final HomeViewModel viewModel;
  final VoidCallback onOpenPlanTab;
  final VoidCallback onOpenMapTab;
  final VoidCallback onOpenProfileTab;
  final VoidCallback onOpenCustomizeWeek;
  final VoidCallback onOpenLogEntry;
  final Future<void> Function(UserLimitation) onOpenLimitationDialog;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final todayCode = _todayWeekdayCode();

    return ListenableBuilder(
      listenable: Listenable.merge([
        viewModel,
        viewModel.loadEvolution,
        viewModel.logEntry,
        viewModel.updateLimitation,
        viewModel.submitCheckin,
      ]),
      builder: (context, _) {
        final evo = viewModel.evolution;
        final plan = viewModel.currentPlan;
        final bodyProgress = viewModel.bodyProgress;

        return SafeArea(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: viewModel.loadEvolution.execute,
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
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const BrandMark(size: 26),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.cardLow,
                                        borderRadius: BorderRadius.circular(AppRadius.pill),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: Text(
                                        'HOY · ${_weekdayFullLabel(todayCode).toUpperCase()}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelMedium?.copyWith(
                                          color: AppColors.primaryText,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Coach IA',
                              onPressed: () => Navigator.of(context).push<void>(
                                MaterialPageRoute(builder: (_) => const CoachScreen()),
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              icon: const Icon(
                                Icons.forum_outlined,
                                color: AppColors.primaryText,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Personalizar splits y reglas IA',
                              onPressed: onOpenCustomizeWeek,
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              icon: const Icon(
                                Icons.tune,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Abrir perfil',
                              child: InkWell(
                                onTap: onOpenProfileTab,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.cardHigh,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.borderStrong),
                                  ),
                                  child: Text(
                                    _initialsFor(user),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          user.fullName?.isNotEmpty == true
                              ? 'Hola, ${user.fullName}'
                              : 'Tu centro de entreno',
                          style: textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          evo != null
                              ? OnboardingLabels.goalTitle(evo.profile.primaryGoal)
                              : 'Seguimiento inteligente de fuerza, carrera y recuperación.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: evo != null
                                ? AppColors.primaryText
                                : AppColors.textSecondary,
                            fontWeight: evo != null ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        if (viewModel.errorMessage != null) ...[
                          InlineErrorBanner(message: viewModel.errorMessage!),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        if (viewModel.loadEvolution.running && evo == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.primary),
                            ),
                          )
                        else if (evo != null) ...[
                          if (evo.profile.medicalClearanceRequired)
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
                                    Icons.health_and_safety_outlined,
                                    color: AppColors.warning,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Aviso de seguridad activo: recuerda validar tu aptitud médica antes de esfuerzos máximos.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          _ReadinessCard(
                            readiness: viewModel.readiness,
                            submitting: viewModel.submitCheckin.running,
                            onCheckin: () => _openCheckinSheet(
                              context,
                              viewModel,
                              evo.limitations,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _PlanHeroCard(
                            plan: plan,
                            todayCode: todayCode,
                            onOpenPlan: onOpenPlanTab,
                            onCustomizeWeek: onOpenCustomizeWeek,
                            onStartSession: (session) async {
                              final repo = context.read<AthleteRepository>();
                              final completed =
                                  await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => WorkoutSessionScreen(
                                    session: session,
                                    onSubmitFeedback: (input) =>
                                        repo.submitSessionFeedback(
                                      input.sessionId,
                                      status: input.status,
                                      rpe: input.rpe,
                                      painLevel: input.painLevel,
                                      nextIntensity: input.nextIntensity,
                                      notes: input.notes,
                                      setLogs: input.setLogs,
                                    ),
                                  ),
                                ),
                              );
                              if (completed == true && context.mounted) {
                                await viewModel.loadEvolution.execute();
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _QuickMetricsGrid(
                            evolution: evo,
                            plan: plan,
                            bodyProgress: bodyProgress,
                            onTapPlan: onOpenPlanTab,
                            onTapMap: onOpenMapTab,
                            onTapProfile: onOpenProfileTab,
                          ),
                          if (bodyProgress != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            _BodyProgressShortcutCard(
                              progress: bodyProgress,
                              onTap: onOpenMapTab,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Tu evolución', style: textTheme.headlineSmall),
                              TextButton.icon(
                                onPressed: viewModel.logEntry.running
                                    ? null
                                    : onOpenLogEntry,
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
                                'Sin molestias activas reportadas. Puedes añadir una desde tu Perfil si aparece alguna.',
                                style: textTheme.bodyMedium,
                              ),
                            )
                          else
                            ...evo.limitations.map(
                              (lim) => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: _LimitationHistoryCard(
                                  limitation: lim,
                                  onUpdate: () => onOpenLimitationDialog(lim),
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
        );
      },
    );
  }

  String _initialsFor(UserModel user) {
    final name = user.fullName?.trim();
    if (name != null && name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      return name[0].toUpperCase();
    }
    return user.email.isNotEmpty ? user.email[0].toUpperCase() : 'K';
  }
}

Future<void> _openCheckinSheet(
  BuildContext context,
  HomeViewModel viewModel,
  List<UserLimitation> limitations,
) async {
  final active = limitations.where((l) => l.isActive).toList();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
    ),
    builder: (_) => _CheckinSheet(
      activeLimitations: active,
      onSubmit: viewModel.submitCheckin.execute,
      submitting: viewModel.submitCheckin.running,
    ),
  );
}

/// Tarjeta de triaje diario: muestra el veto determinista de la IA.
class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({
    required this.readiness,
    required this.onCheckin,
    required this.submitting,
  });

  final ReadinessToday? readiness;
  final VoidCallback onCheckin;
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final decision = readiness?.decision;
    final hasCheckin = readiness?.checkin != null;

    late final Color accent;
    late final Color surface;
    late final IconData icon;
    late final String title;
    late final String message;

    switch (decision?.decision) {
      case 'seek_medical':
        accent = AppColors.danger;
        surface = AppColors.dangerSurface;
        icon = Icons.medical_services_outlined;
        title = 'Parar y consultar';
        message = decision!.reason.isNotEmpty
            ? decision.reason
            : 'Tu dolor reportado requiere valoración médica antes de entrenar.';
      case 'hold_all':
        accent = AppColors.danger;
        surface = AppColors.dangerSurface;
        icon = Icons.pause_circle_outline;
        title = 'Hoy toca descansar';
        message = decision!.reason.isNotEmpty
            ? decision.reason
            : 'Las reglas clínicas bloquean el entrenamiento de hoy.';
      case 'hold_running':
        accent = AppColors.warning;
        surface = AppColors.warningSurface;
        icon = Icons.directions_walk;
        title = 'Hoy no corras';
        message = decision!.reason.isNotEmpty
            ? decision.reason
            : 'Cambiamos la carrera por trabajo protector de bajo impacto.';
      case 'go_reduced':
        accent = AppColors.primary;
        surface = AppColors.cardHigh;
        icon = Icons.trending_down;
        title = 'Bajamos la carga';
        message = decision!.reason.isNotEmpty
            ? decision.reason
            : 'Entrena, pero con menos volumen e intensidad de lo previsto.';
      case 'go':
        accent = AppColors.success;
        surface = AppColors.cardHigh;
        icon = Icons.bolt;
        title = 'Luz verde';
        message = decision!.reason.isNotEmpty
            ? decision.reason
            : 'Sin señales de riesgo hoy: respeta el plan y avisa si algo cambia.';
      default:
        accent = AppColors.info;
        surface = AppColors.cardLow;
        icon = Icons.self_improvement;
        title = '¿Cómo te sientes hoy?';
        message = 'Check-in de 20 segundos: dolor, sueño y fatiga. La IA puede '
            'recomendarte no correr si las molestias persisten.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (decision != null)
                Text(
                  _decisionLabel(decision.decision),
                  style: textTheme.labelSmall?.copyWith(color: accent),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          if (decision?.recheckAfterHours != null) ...[
            const SizedBox(height: 4),
            Text(
              'Reevalúa en ${decision!.recheckAfterHours} h.',
              style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(
              onPressed: submitting ? null : onCheckin,
              style: FilledButton.styleFrom(
                backgroundColor: accent.withValues(alpha: 0.18),
                foregroundColor: accent,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: const Size(0, 36),
              ),
              child: Text(
                submitting
                    ? 'Guardando…'
                    : hasCheckin
                        ? 'Actualizar check-in'
                        : 'Hacer check-in',
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _decisionLabel(String decision) {
    switch (decision) {
      case 'seek_medical':
        return 'CONSULTA MÉDICA';
      case 'hold_all':
        return 'DESCANSO';
      case 'hold_running':
        return 'SIN CARRERA';
      case 'go_reduced':
        return 'CARGA REDUCIDA';
      case 'go':
        return 'ADELANTE';
      default:
        return decision.toUpperCase();
    }
  }
}

/// Bottom sheet de check-in diario con dolor actual/24 h, sueño y fatiga.
class _CheckinSheet extends StatefulWidget {
  const _CheckinSheet({
    required this.activeLimitations,
    required this.onSubmit,
    required this.submitting,
  });

  final List<UserLimitation> activeLimitations;
  final Future<void> Function(DailyCheckinInput input) onSubmit;
  final bool submitting;

  @override
  State<_CheckinSheet> createState() => _CheckinSheetState();
}

class _CheckinSheetState extends State<_CheckinSheet> {
  int _painNow = 0;
  int _pain24h = 0;
  double _sleepHours = 7.5;
  int _fatigue = 3;
  int? _injuryTagId;
  final _noteController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.activeLimitations.length == 1) {
      _injuryTagId = widget.activeLimitations.first.injuryTagId;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final note = _noteController.text.trim();
    await widget.onSubmit((
      painNow: _painNow,
      pain24h: _pain24h,
      injuryTagId: _injuryTagId,
      sleepHours: _sleepHours,
      fatigue: _fatigue,
      note: note.isEmpty ? null : note,
    ));
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Check-in de hoy', style: textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Sé honesto: si hay dolor, la IA puede cambiarte o vetarte la sesión.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            _SliderRow(
              label: 'Dolor ahora',
              value: _painNow.toDouble(),
              max: 10,
              divisions: 10,
              display: '$_painNow/10',
              onChanged: (v) => setState(() => _painNow = v.round()),
            ),
            _SliderRow(
              label: 'Dolor últimas 24 h',
              value: _pain24h.toDouble(),
              max: 10,
              divisions: 10,
              display: '$_pain24h/10',
              onChanged: (v) => setState(() => _pain24h = v.round()),
            ),
            _SliderRow(
              label: 'Sueño',
              value: _sleepHours,
              max: 12,
              divisions: 24,
              display: '${_sleepHours.toStringAsFixed(1)} h',
              onChanged: (v) => setState(() => _sleepHours = v),
            ),
            _SliderRow(
              label: 'Fatiga',
              value: _fatigue.toDouble(),
              max: 10,
              divisions: 10,
              display: '$_fatigue/10',
              onChanged: (v) => setState(() => _fatigue = v.round()),
            ),
            if (widget.activeLimitations.length > 1) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: _injuryTagId,
                decoration: const InputDecoration(labelText: '¿Dónde duele?'),
                dropdownColor: AppColors.cardHigh,
                items: widget.activeLimitations
                    .map(
                      (l) => DropdownMenuItem(
                        value: l.injuryTagId,
                        child: Text(l.injuryTag.name),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _injuryTagId = v),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Nota (opcional)',
                hintText: 'Ej. molestia al bajar escaleras',
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || widget.submitting ? null : _submit,
                child: Text(_saving ? 'Evaluando…' : 'Evaluar mi día'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.max,
    required this.divisions,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final int divisions;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: textTheme.bodySmall),
            Text(
              display,
              style: textTheme.bodySmall?.copyWith(color: AppColors.primaryText),
            ),
          ],
        ),
        Slider(
          value: value,
          max: max,
          divisions: divisions,
          activeColor: AppColors.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _PlanHeroCard extends StatelessWidget {
  const _PlanHeroCard({
    required this.plan,
    required this.todayCode,
    required this.onOpenPlan,
    required this.onCustomizeWeek,
    required this.onStartSession,
  });

  final TrainingPlan? plan;
  final String todayCode;
  final VoidCallback onOpenPlan;
  final VoidCallback onCustomizeWeek;
  final Future<void> Function(TrainingSession session) onStartSession;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasPlan = plan != null;
    TrainingSession? todaySession;
    var completedSessions = 0;

    if (plan != null) {
      for (final s in plan!.sessions) {
        if (s.status == 'completed') completedSessions += 1;
        if (s.weekday == todayCode) todaySession = s;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardHigh,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hasPlan ? 'Plan semanal · v${plan!.version}' : 'Microciclo Semana 1',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              if (hasPlan)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.borderStrong),
                  ),
                  child: Text(
                    '$completedSessions/${plan!.sessions.length} hechas',
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 11,
                      color: completedSessions == plan!.sessions.length &&
                              plan!.sessions.isNotEmpty
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasPlan
                ? (todaySession != null
                    ? 'Hoy: ${todaySession.title}'
                    : '${_weekdayFullLabel(todayCode)}: Recuperación activa')
                : 'Activa tu microciclo Semana 1',
            style: textTheme.titleMedium?.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            hasPlan
                ? (todaySession != null
                    ? '${todaySession.estimatedMinutes} min · RPE ${todaySession.targetRpe}/10 · ${todaySession.objective}'
                    : '${plan!.sessions.length} sesiones L–D · ${plan!.weeklyFocus}')
                : 'Genera tu plan adaptado a tus días, lesiones y equipo para empezar.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          if (hasPlan) ...[
            const SizedBox(height: 14),
            _WeekdayComplianceStrip(plan: plan!, todayCode: todayCode),
            if (todaySession != null && todaySession.items.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...todaySession.items.take(2).map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(top: 6),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.exercise?.name ?? 'Bloque guiado',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        '${item.sets}× ${item.prescription}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelMedium?.copyWith(
                                          fontSize: 11,
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          if (todaySession != null && todaySession.items.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => onStartSession(todaySession!),
                icon: Icon(
                  todaySession.status == 'completed'
                      ? Icons.replay_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  todaySession.status == 'completed'
                      ? 'Repetir entreno de hoy'
                      : 'Iniciar entreno de hoy',
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onOpenPlan,
                    child: const Text(
                      'Ver semana',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCustomizeWeek,
                    child: const Text(
                      'Personalizar',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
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
        ],
      ),
    );
  }
}

class _WeekdayComplianceStrip extends StatelessWidget {
  const _WeekdayComplianceStrip({
    required this.plan,
    required this.todayCode,
  });

  final TrainingPlan plan;
  final String todayCode;

  @override
  Widget build(BuildContext context) {
    final byDay = <String, TrainingSession>{};
    for (final s in plan.sessions) {
      byDay[s.weekday] = s;
    }

    return Row(
      children: _weekdayCodes.map((day) {
        final session = byDay[day.code];
        final isToday = day.code == todayCode;
        final isCompleted = session?.status == 'completed';
        final hasSession = session != null;

        Color bg = AppColors.surface;
        Color border = isToday ? AppColors.primary : AppColors.border;
        Color text = isToday ? AppColors.textPrimary : AppColors.textMuted;

        if (isCompleted) {
          bg = AppColors.success.withValues(alpha: 0.16);
          border = AppColors.success;
          text = AppColors.success;
        } else if (hasSession && isToday) {
          bg = AppColors.primary.withValues(alpha: 0.18);
          text = AppColors.primaryText;
        } else if (hasSession) {
          bg = AppColors.cardLow;
          text = AppColors.textSecondary;
        }

        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: day.code == 'sun' ? 0 : 6),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: border, width: isToday ? 1.5 : 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  day.short,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
                const SizedBox(height: 4),
                Icon(
                  isCompleted
                      ? Icons.check_circle
                      : (hasSession ? Icons.circle : Icons.remove),
                  size: isCompleted ? 12 : 7,
                  color: isCompleted
                      ? AppColors.success
                      : (hasSession
                          ? (isToday ? AppColors.primary : AppColors.textMuted)
                          : AppColors.borderStrong),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _QuickMetricsGrid extends StatelessWidget {
  const _QuickMetricsGrid({
    required this.evolution,
    required this.plan,
    required this.bodyProgress,
    required this.onTapPlan,
    required this.onTapMap,
    required this.onTapProfile,
  });

  final AthleteEvolutionSummary evolution;
  final TrainingPlan? plan;
  final BodyProgressSummary? bodyProgress;
  final VoidCallback onTapPlan;
  final VoidCallback onTapMap;
  final VoidCallback onTapProfile;

  @override
  Widget build(BuildContext context) {
    final completed = plan?.sessions.where((s) => s.status == 'completed').length ?? 0;
    final total = plan?.sessions.length ?? evolution.weeklyTotalSessions;
    final activeLims = evolution.limitations.where((l) => l.isActive).toList();
    final maxPain = activeLims.isEmpty
        ? 0
        : activeLims.map((l) => l.currentPainLevel).reduce((a, b) => a > b ? a : b);

    String raceHeadline = 'Sin eventos';
    String raceSub = 'Temporada libre';
    if (evolution.raceEvents.isNotEmpty) {
      final firstRace = evolution.raceEvents.first;
      raceHeadline = firstRace.eventName?.isNotEmpty == true
          ? firstRace.eventName!
          : OnboardingLabels.raceTitle(firstRace.distance);
      if (firstRace.eventDate != null) {
        final days = firstRace.eventDate!.difference(DateTime.now()).inDays;
        raceSub = days >= 0
            ? 'En $days días · Prioridad ${firstRace.priority}'
            : OnboardingLabels.formatDateShort(firstRace.eventDate!);
      } else {
        raceSub = 'Prioridad ${firstRace.priority}';
      }
    }

    String weakestHint = 'Completa tu 1.ª sesión';
    if (bodyProgress != null && bodyProgress!.zones.isNotEmpty) {
      final sorted = [...bodyProgress!.zones]
        ..sort((a, b) => a.scorePct.compareTo(b.scorePct));
      final weak = sorted.first;
      weakestHint = 'Pendiente: ${weak.label} ${weak.scorePct.toStringAsFixed(0)}%';
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                icon: Icons.check_circle_outline,
                accent: AppColors.primary,
                label: 'SESIONES SEMANA',
                value: total > 0 ? '$completed / $total' : 'Sin plan',
                subtitle: plan != null ? 'Adherencia microciclo' : 'Activa tu semana',
                onTap: onTapPlan,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _KpiTile(
                icon: Icons.accessibility_new_rounded,
                accent: AppColors.secondary,
                label: 'MAPA FUERZA',
                value: bodyProgress != null
                    ? '${bodyProgress!.overallScorePct.toStringAsFixed(0)}%'
                    : '0%',
                subtitle: weakestHint,
                onTap: onTapMap,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                icon: Icons.flag_outlined,
                accent: AppColors.info,
                label: 'PRÓXIMA META',
                value: raceHeadline,
                subtitle: raceSub,
                onTap: onTapProfile,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _KpiTile(
                icon: Icons.healing_outlined,
                accent: activeLims.isEmpty ? AppColors.success : AppColors.warning,
                label: 'ARTICULACIONES',
                value: activeLims.isEmpty ? 'Estable' : '${activeLims.length} activas',
                subtitle: activeLims.isEmpty
                    ? 'Dolor 0/10 reportado'
                    : 'Molestia máx. $maxPain/10',
                onTap: onTapProfile,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.icon,
    required this.accent,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(14),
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
                Icon(icon, size: 15, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(fontSize: 10.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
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
    final previewZones = progress.zones.take(4).toList();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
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
            if (previewZones.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: previewZones.map((zone) {
                  final fill = (zone.scorePct / 100.0).clamp(0.0, 1.0);
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: zone == previewZones.last ? 0 : 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  zone.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                '${zone.scorePct.toStringAsFixed(0)}%',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 10.5,
                                  color: zone.scorePct > 0
                                      ? AppColors.primaryText
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              value: fill > 0 ? fill : 0.03,
                              minHeight: 5,
                              backgroundColor: AppColors.surface,
                              color: zone.scorePct > 0
                                  ? AppColors.primary
                                  : AppColors.borderStrong,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileHubTab extends StatelessWidget {
  const _ProfileHubTab({
    required this.user,
    required this.viewModel,
    required this.onEditProfile,
    required this.onOpenCustomizeWeek,
    required this.onOpenLimitationDialog,
  });

  final UserModel user;
  final HomeViewModel viewModel;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenCustomizeWeek;
  final Future<void> Function(UserLimitation) onOpenLimitationDialog;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.loadEvolution]),
      builder: (context, _) {
        final evo = viewModel.evolution;
        final intensityKey = evo?.profile.intensityPreference ?? 'balanced';
        final intensityLabel =
            OnboardingLabels.intensityPreferences[intensityKey]?.title ?? 'Equilibrado';

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.canvas,
            surfaceTintColor: Colors.transparent,
            title: const Text('Perfil y Ajustes'),
          ),
          body: SafeArea(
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
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.cardHigh,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(color: AppColors.borderStrong),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.18),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.primary),
                                ),
                                child: Text(
                                  (user.fullName?.isNotEmpty == true
                                          ? user.fullName![0]
                                          : user.email[0])
                                      .toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.fullName?.isNotEmpty == true
                                          ? user.fullName!
                                          : 'Atleta KallpaTrain',
                                      style: textTheme.titleMedium,
                                    ),
                                    Text(
                                      user.email,
                                      style: textTheme.bodySmall
                                          ?.copyWith(color: AppColors.textMuted),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(AppRadius.pill),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: Text(
                                        intensityLabel,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (evo != null) ...[
                          _ProfileOverviewCard(
                            evolution: evo,
                            onEdit: onEditProfile,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          InkWell(
                            onTap: onOpenCustomizeWeek,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.cardLow,
                                borderRadius: BorderRadius.circular(AppRadius.card),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.tune, color: AppColors.primaryText),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Splits semanales y reglas IA',
                                          style: textTheme.titleSmall,
                                        ),
                                        Text(
                                          evo.profile.weeklyCustomConfig.hasAnyCustomization
                                              ? 'Configuración personalizada activa'
                                              : 'Configura grupos por día, cardio o notas libres',
                                          style: textTheme.bodySmall
                                              ?.copyWith(color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (evo.raceEvents.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            _SeasonRacesCard(races: evo.raceEvents),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          Text('Cuidado articular', style: textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.sm),
                          if (evo.limitations.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.cardLow,
                                borderRadius: BorderRadius.circular(AppRadius.card),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                'Sin molestias activas reportadas.',
                                style: textTheme.bodyMedium,
                              ),
                            )
                          else
                            ...evo.limitations.map(
                              (lim) => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: _LimitationHistoryCard(
                                  limitation: lim,
                                  onUpdate: () => onOpenLimitationDialog(lim),
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: viewModel.authRepository.logout,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              backgroundColor: AppColors.dangerSurface,
                              side: const BorderSide(color: AppColors.danger),
                            ),
                            icon: const Icon(Icons.logout),
                            label: const Text('Cerrar sesión'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
