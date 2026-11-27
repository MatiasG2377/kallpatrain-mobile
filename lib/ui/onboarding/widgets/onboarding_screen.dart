import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/onboarding_draft_storage.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/inline_error_banner.dart';
import '../view_models/onboarding_view_model.dart';
import 'steps/step_location_equipment.dart';
import 'steps/step_metrics_review.dart';
import 'steps/step_motivation_season.dart';
import 'steps/step_profile_basics.dart';
import 'steps/step_safety_health.dart';
import 'steps/step_week_lifestyle.dart';

/// Asistente de configuración inicial en 6 pasos desahogados con borrador local.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.viewModel,
    this.isEditing = false,
  });

  final OnboardingViewModel? viewModel;
  final bool isEditing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _scrollController = ScrollController();
  late final OnboardingViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        OnboardingViewModel(
          athleteRepository: context.read<AthleteRepository>(),
          authRepository: context.read<AuthRepository>(),
          draftStorage: context.read<OnboardingDraftStorage>(),
          isEditing: widget.isEditing,
        );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _resetScrollTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _handleNext() async {
    final prevStep = _viewModel.currentStep;
    await _viewModel.saveAndNext.execute();
    if (!mounted) return;
    if (_viewModel.currentStep != prevStep) {
      _resetScrollTop();
    }
    final res = _viewModel.saveAndNext.result;
    if (widget.isEditing && res is Ok<bool> && res.value) {
      _popToHome();
    }
  }

  Future<void> _handleSaveAndExit() async {
    await _viewModel.saveAndExitEdit.execute();
    if (!mounted) return;
    final res = _viewModel.saveAndExitEdit.result;
    if (res is Ok<bool> && res.value) {
      _popToHome();
    }
  }

  void _popToHome() {
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _viewModel,
        _viewModel.loadWorkspace,
        _viewModel.saveAndNext,
        _viewModel.saveAndExitEdit,
        _viewModel.addRaceEvent,
        _viewModel.removeRaceEvent,
      ]),
      builder: (context, _) {
        final step = _viewModel.currentStep;
        final isLastStep = step == OnboardingViewModel.totalSteps - 1;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                _OnboardingHeader(
                  currentStep: step,
                  totalSteps: OnboardingViewModel.totalSteps,
                  isEditing: widget.isEditing,
                  draftSaved: _viewModel.draftSavedIndicator,
                  onSelectStep: (index) {
                    _viewModel.jumpToStep(index);
                    _resetScrollTop();
                  },
                  onExit: widget.isEditing
                      ? _popToHome
                      : () => _viewModel.authRepository.logout(),
                ),
                Expanded(
                  child: _buildBody(context, step),
                ),
                if (!_viewModel.loadWorkspace.running &&
                    !_viewModel.loadWorkspace.error)
                  _OnboardingFooter(
                    canGoBack: step > 0,
                    isEditing: widget.isEditing,
                    isBusy: _viewModel.isBusy,
                    isLastStep: isLastStep,
                    onBack: () {
                      _viewModel.goToPreviousStep();
                      _resetScrollTop();
                    },
                    onSaveEdit: _handleSaveAndExit,
                    onNext: _handleNext,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, int step) {
    if (_viewModel.loadWorkspace.running) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_viewModel.loadWorkspace.error) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InlineErrorBanner(
                  message: _viewModel.errorMessage ??
                      'No pudimos cargar tu configuración.',
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: _viewModel.loadWorkspace.execute,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_viewModel.errorMessage != null) ...[
                InlineErrorBanner(message: _viewModel.errorMessage!),
                const SizedBox(height: AppSpacing.md),
              ],
              _stepWidget(step),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepWidget(int step) {
    switch (step) {
      case 0:
        return StepProfileBasics(viewModel: _viewModel);
      case 1:
        return StepMotivationSeason(viewModel: _viewModel);
      case 2:
        return StepWeekLifestyle(viewModel: _viewModel);
      case 3:
        return StepLocationEquipment(viewModel: _viewModel);
      case 4:
        return StepSafetyHealth(viewModel: _viewModel);
      default:
        return StepMetricsReview(viewModel: _viewModel);
    }
  }
}

class _OnboardingHeader extends StatelessWidget {
  const _OnboardingHeader({
    required this.currentStep,
    required this.totalSteps,
    required this.isEditing,
    required this.draftSaved,
    required this.onSelectStep,
    required this.onExit,
  });

  final int currentStep;
  final int totalSteps;
  final bool isEditing;
  final bool draftSaved;
  final ValueChanged<int> onSelectStep;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: BrandMark(size: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Paso ${currentStep + 1} de $totalSteps',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppColors.primaryText,
                            ),
                      ),
                      if (draftSaved && !isEditing)
                        Text(
                          'Borrador guardado',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontSize: 10.5,
                                color: AppColors.textMuted,
                              ),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: onExit,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, AppSpacing.minTouchTarget),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      foregroundColor: AppColors.textMuted,
                    ),
                    child: Text(isEditing ? 'Cancelar' : 'Salir'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: List.generate(totalSteps, (index) {
                  final active = index <= currentStep;
                  final canTap = isEditing || index < currentStep;
                  return Expanded(
                    child: InkWell(
                      onTap: canTap ? () => onSelectStep(index) : null,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Container(
                          height: 4,
                          margin: EdgeInsets.only(
                            right: index == totalSteps - 1 ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            color: active ? AppColors.primary : AppColors.cardHigh,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingFooter extends StatelessWidget {
  const _OnboardingFooter({
    required this.canGoBack,
    required this.isEditing,
    required this.isBusy,
    required this.isLastStep,
    required this.onBack,
    required this.onSaveEdit,
    required this.onNext,
  });

  final bool canGoBack;
  final bool isEditing;
  final bool isBusy;
  final bool isLastStep;
  final VoidCallback onBack;
  final VoidCallback onSaveEdit;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Row(
            children: [
              if (canGoBack) ...[
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: isBusy ? null : onBack,
                    child: const Text('Atrás'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ] else if (isEditing && !isLastStep) ...[
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: isBusy ? null : onSaveEdit,
                    child: const Text('Guardar'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                flex: 3,
                child: FilledButton(
                  onPressed: isBusy ? null : onNext,
                  child: isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.textMuted,
                          ),
                        )
                      : Text(isLastStep ? 'Finalizar perfil' : 'Continuar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
