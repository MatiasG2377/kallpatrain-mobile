import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/selectable_option_card.dart';
import '../../view_models/onboarding_view_model.dart';
import '../onboarding_labels.dart';

/// Paso 5: Cribado médico PAR-Q, molestias inline (activas/pasadas) y ciclo opcional.
class StepSafetyHealth extends StatefulWidget {
  const StepSafetyHealth({super.key, required this.viewModel});

  final OnboardingViewModel viewModel;

  @override
  State<StepSafetyHealth> createState() => _StepSafetyHealthState();
}

class _StepSafetyHealthState extends State<StepSafetyHealth> {
  final Map<int, TextEditingController> _noteControllers = {};
  late final TextEditingController _cycleNotesController;

  @override
  void initState() {
    super.initState();
    _cycleNotesController =
        TextEditingController(text: widget.viewModel.menstrualCycleNotes);
  }

  TextEditingController _controllerFor(InlineLimitationDraft draft) {
    return _noteControllers.putIfAbsent(
      draft.tag.id,
      () => TextEditingController(text: draft.notes),
    );
  }

  @override
  void dispose() {
    for (final ctrl in _noteControllers.values) {
      ctrl.dispose();
    }
    _cycleNotesController.dispose();
    super.dispose();
  }

  bool _parqValue(OnboardingViewModel vm, String key) {
    switch (key) {
      case 'chest_pain':
        return vm.parqChestPain;
      case 'dizziness':
        return vm.parqDizziness;
      case 'heart_condition':
        return vm.parqHeartCondition;
      case 'bone_joint_issue':
        return vm.parqBoneJointIssue;
      case 'medical_advice':
        return vm.parqMedicalAdvice;
      default:
        return false;
    }
  }

  void _setParqValue(OnboardingViewModel vm, String key, bool value) {
    vm.updateField(() {
      switch (key) {
        case 'chest_pain':
          vm.parqChestPain = value;
        case 'dizziness':
          vm.parqDizziness = value;
        case 'heart_condition':
          vm.parqHeartCondition = value;
        case 'bone_joint_issue':
          vm.parqBoneJointIssue = value;
        case 'medical_advice':
          vm.parqMedicalAdvice = value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Salud y seguridad', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Primero nos aseguramos de que entrenar sea seguro para ti. Toca cualquier zona para ajustarla al instante.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('Chequeo rápido de seguridad (PAR-Q)', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.parqQuestions.map((item) {
          final isYes = _parqValue(vm, item.key);
          return Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cardLow,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(
                color: isYes ? AppColors.warning : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.question,
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Switch(
                  value: isYes,
                  activeThumbColor: AppColors.warning,
                  onChanged: (v) => _setParqValue(vm, item.key, v),
                ),
              ],
            ),
          );
        }),

        if (vm.medicalClearanceRequired) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF2B2112),
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.warning),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.health_and_safety_outlined,
                  color: AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Recomendamos contar con autorización médica antes de iniciar cargas altas o intervalos intensos. Guardaremos esta precaución en tu perfil.',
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

        const SizedBox(height: AppSpacing.lg),
        Text('Molestias actuales o lesiones pasadas', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Toca una o más zonas para activarlas y ajustar intensidad directamente.',
          style: textTheme.bodyMedium?.copyWith(fontSize: 12.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),

        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: vm.inlineLimitations.values.map((draft) {
            return ChoiceChipCard(
              label: draft.tag.name,
              selected: draft.selected,
              onTap: () => vm.toggleInlineLimitation(draft.tag.id),
            );
          }).toList(),
        ),

        const SizedBox(height: AppSpacing.md),
        ...vm.inlineLimitations.values.where((d) => d.selected).map((draft) {
          final noteCtrl = _controllerFor(draft);
          return Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(draft.tag.name, style: textTheme.titleMedium),
                    ),
                    TextButton(
                      onPressed: () => vm.toggleInlineLimitation(draft.tag.id),
                      child: const Text(
                        'Quitar',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChipCard(
                        label: 'Molestia actual',
                        selected: draft.isActive,
                        onTap: () => vm.updateField(() => draft.isActive = true),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ChoiceChipCard(
                        label: 'Lesión pasada (ya superada)',
                        selected: !draft.isActive,
                        onTap: () => vm.updateField(() {
                          draft.isActive = false;
                          draft.painLevel = 0;
                        }),
                      ),
                    ),
                  ],
                ),
                if (draft.isActive) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Dolor actual: ${draft.painLevel} / 10',
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
                  ),
                  Slider(
                    value: draft.painLevel.toDouble(),
                    min: 0,
                    max: 10,
                    divisions: 10,
                    activeColor:
                        draft.painLevel >= 6 ? AppColors.danger : AppColors.primary,
                    onChanged: (value) =>
                        vm.updateField(() => draft.painLevel = value.round()),
                  ),
                  Row(
                    children: OnboardingLabels.severities.entries.map((entry) {
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: entry.key == 'severe' ? 0 : AppSpacing.sm,
                          ),
                          child: ChoiceChipCard(
                            label: entry.value,
                            selected: draft.severity == entry.key,
                            onTap: () =>
                                vm.updateField(() => draft.severity = entry.key),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                LabeledTextField(
                  label: '¿Cuándo aparece o qué cuidamos? (opcional)',
                  controller: noteCtrl,
                  hintText: 'Ej. Al bajar escaleras o tras correr 5 km',
                  onChanged: (value) => vm.updateField(() => draft.notes = value),
                ),
              ],
            ),
          );
        }),

        if (vm.biologicalSex == 'female') ...[
          const SizedBox(height: AppSpacing.md),
          Container(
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Considerar ciclo menstrual (opcional)',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ayuda a adaptar semanas de mayor energía o descarga.',
                            style: textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Switch(
                      value: vm.menstrualTrackingEnabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) =>
                          vm.updateField(() => vm.menstrualTrackingEnabled = v),
                    ),
                  ],
                ),
                if (vm.menstrualTrackingEnabled) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Duración aproximada: ${vm.menstrualCycleLengthDays ?? 28} días',
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
                  ),
                  Slider(
                    value: (vm.menstrualCycleLengthDays ?? 28).toDouble().clamp(20, 45),
                    min: 20,
                    max: 45,
                    divisions: 25,
                    activeColor: AppColors.primary,
                    onChanged: (v) => vm.updateField(
                      () => vm.menstrualCycleLengthDays = v.round(),
                    ),
                  ),
                  LabeledTextField(
                    label: 'Notas sobre síntomas o energía (opcional)',
                    controller: _cycleNotesController,
                    hintText: 'Ej. Mayor fatiga en los primeros días',
                    onChanged: (v) =>
                        vm.updateField(() => vm.menstrualCycleNotes = v),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
