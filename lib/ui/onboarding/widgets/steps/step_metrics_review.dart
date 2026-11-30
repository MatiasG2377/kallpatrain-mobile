import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../view_models/onboarding_view_model.dart';
import '../onboarding_labels.dart';

/// Paso 6: Marcas adaptativas según nivel, notas libres, resumen y consentimientos obligatorios.
class StepMetricsReview extends StatefulWidget {
  const StepMetricsReview({super.key, required this.viewModel});

  final OnboardingViewModel viewModel;

  @override
  State<StepMetricsReview> createState() => _StepMetricsReviewState();
}

class _StepMetricsReviewState extends State<StepMetricsReview> {
  final _weeklyKmController = TextEditingController();
  final _best5kMinController = TextEditingController();
  final _restingHrController = TextEditingController();
  final _squatController = TextEditingController();
  final _benchController = TextEditingController();
  final _deadliftController = TextEditingController();
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final vm = widget.viewModel;
    if (vm.weeklyRunKm != null) {
      _weeklyKmController.text = vm.weeklyRunKm!.toStringAsFixed(1);
    }
    if (vm.best5kMinutes != null) {
      _best5kMinController.text = vm.best5kMinutes!.toStringAsFixed(0);
    }
    if (vm.restingHr != null) {
      _restingHrController.text = vm.restingHr.toString();
    }
    if (vm.squatKg != null) {
      _squatController.text = vm.squatKg!.toStringAsFixed(0);
    }
    if (vm.benchKg != null) {
      _benchController.text = vm.benchKg!.toStringAsFixed(0);
    }
    if (vm.deadliftKg != null) {
      _deadliftController.text = vm.deadliftKg!.toStringAsFixed(0);
    }
    _notesController = TextEditingController(text: vm.notesForAi);
  }

  @override
  void dispose() {
    _weeklyKmController.dispose();
    _best5kMinController.dispose();
    _restingHrController.dispose();
    _squatController.dispose();
    _benchController.dispose();
    _deadliftController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double? _parseDouble(String raw) => double.tryParse(raw.replaceAll(',', '.').trim());

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final textTheme = Theme.of(context).textTheme;
    final activeLimitationsCount =
        vm.inlineLimitations.values.where((d) => d.selected && d.isActive).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Marcas y confirmación', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          vm.showAdvancedMetrics
              ? 'Como ya tienes experiencia, puedes sumar tus marcas de referencia (opcional).'
              : 'Para empezar solo necesitas lo básico. Si no conoces un dato, déjalo vacío.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: _NumberBox(
                label: 'Km/sem corriendo',
                controller: _weeklyKmController,
                hintText: 'Ej. 12',
                onChanged: (v) => vm.updateField(() => vm.weeklyRunKm = _parseDouble(v)),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _NumberBox(
                label: 'Pulso en reposo (ppm)',
                controller: _restingHrController,
                hintText: 'Ej. 62',
                onChanged: (v) => vm.updateField(
                  () => vm.restingHr = int.tryParse(v.trim()),
                ),
              ),
            ),
          ],
        ),

        if (vm.showAdvancedMetrics) ...[
          const SizedBox(height: AppSpacing.md),
          _NumberBox(
            label: 'Tiempo aproximado en 5K (min)',
            controller: _best5kMinController,
            hintText: 'Ej. 26',
            onChanged: (v) => vm.updateField(() => vm.best5kMinutes = _parseDouble(v)),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _NumberBox(
                  label: 'Sentadilla (kg)',
                  controller: _squatController,
                  hintText: 'Ej. 80',
                  onChanged: (v) => vm.updateField(() => vm.squatKg = _parseDouble(v)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _NumberBox(
                  label: 'Banca (kg)',
                  controller: _benchController,
                  hintText: 'Ej. 60',
                  onChanged: (v) => vm.updateField(() => vm.benchKg = _parseDouble(v)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _NumberBox(
                  label: 'P. muerto (kg)',
                  controller: _deadliftController,
                  hintText: 'Ej. 100',
                  onChanged: (v) => vm.updateField(() => vm.deadliftKg = _parseDouble(v)),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: AppSpacing.lg),
        Text(
          'Notas adicionales (horarios, preferencias)',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _notesController,
          maxLines: 3,
          onChanged: (v) => vm.updateField(() => vm.notesForAi = v),
          style: textTheme.bodyLarge?.copyWith(fontSize: 15),
          cursorColor: AppColors.primary,
          decoration: const InputDecoration(
            hintText: 'Ej. Prefiero sesiones cortas los miércoles y cuidar mi rodilla.',
          ),
        ),

        const SizedBox(height: AppSpacing.lg),
        Container(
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
              Text('Resumen de tu perfil', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Meta: ${OnboardingLabels.goalTitle(vm.primaryGoal)} · Tono ${OnboardingLabels.toneTitle(vm.coachingTone)}',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 2),
              Text(
                'Exigencia: ${OnboardingLabels.intensityTitle(vm.intensityPreference)} · ${vm.sessionDurationMinutes != null ? 'Máx. ${vm.sessionDurationMinutes} min' : 'Duración incremental por IA'}',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 2),
              Text(
                'Fuerza: ${OnboardingLabels.formatWeekdays(vm.strengthWeekdays.toList())}',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 2),
              Text(
                'Running: ${OnboardingLabels.formatWeekdays(vm.runningWeekdays.toList())}',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 2),
              Text(
                'Seguridad: ${vm.medicalClearanceRequired ? 'Con revisión médica recomendada' : 'Sin alertas PAR-Q'} · $activeLimitationsCount molestias activas',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.primary,
          value: vm.acceptTerms,
          title: const Text('Acepto los términos y condiciones de uso de KallpaTrain.'),
          onChanged: (v) => vm.updateField(() => vm.acceptTerms = v ?? false),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.primary,
          value: vm.acceptAiData,
          title: const Text(
            'Autorizo el uso de mis datos físicos y de salud para personalizar mis entrenamientos.',
          ),
          onChanged: (v) => vm.updateField(() => vm.acceptAiData = v ?? false),
        ),
      ],
    );
  }
}

class _NumberBox extends StatelessWidget {
  const _NumberBox({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: onChanged,
          style: textTheme.bodyLarge?.copyWith(fontSize: 15),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(hintText: hintText),
        ),
      ],
    );
  }
}
