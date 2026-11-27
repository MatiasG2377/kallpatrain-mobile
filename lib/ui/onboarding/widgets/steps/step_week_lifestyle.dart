import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/selectable_option_card.dart';
import '../../view_models/onboarding_view_model.dart';
import '../onboarding_labels.dart';

/// Paso 3: Experiencia e historial, días reales L-D, franja horaria, sueño, ocupación y nutrición.
class StepWeekLifestyle extends StatefulWidget {
  const StepWeekLifestyle({super.key, required this.viewModel});

  final OnboardingViewModel viewModel;

  @override
  State<StepWeekLifestyle> createState() => _StepWeekLifestyleState();
}

class _StepWeekLifestyleState extends State<StepWeekLifestyle> {
  late final TextEditingController _dietController;

  @override
  void initState() {
    super.initState();
    _dietController = TextEditingController(text: widget.viewModel.dietaryRestrictions);
  }

  @override
  void dispose() {
    _dietController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tu semana y estilo de vida', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Define qué días reales puedes entrenar y cómo es tu descanso fuera del gimnasio.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('Experiencia en entrenamiento de fuerza', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.experiences.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SelectableOptionCard(
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              selected: vm.strengthExperience == entry.key,
              onTap: () => vm.updateField(() => vm.strengthExperience = entry.key),
            ),
          );
        }),

        const SizedBox(height: AppSpacing.md),
        Text('Experiencia corriendo', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.experiences.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SelectableOptionCard(
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              selected: vm.runningExperience == entry.key,
              onTap: () => vm.updateField(() => vm.runningExperience = entry.key),
            ),
          );
        }),

        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.cardLow,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text('Años entrenando de forma constante'),
              ),
              IconButton(
                onPressed: vm.yearsTraining > 0
                    ? () => vm.updateField(() => vm.yearsTraining -= 1)
                    : null,
                tooltip: 'Reducir años',
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              SizedBox(
                width: 44,
                child: Center(
                  child: Text('${vm.yearsTraining}', style: textTheme.titleMedium),
                ),
              ),
              IconButton(
                onPressed: vm.yearsTraining < 50
                    ? () => vm.updateField(() => vm.yearsTraining += 1)
                    : null,
                tooltip: 'Aumentar años',
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),
        Text('¿Qué días entrenas fuerza?', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Elegidos: ${vm.strengthWeekdays.length} días',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryText),
        ),
        const SizedBox(height: AppSpacing.sm),
        _WeekdayPickerRow(
          selected: vm.strengthWeekdays,
          onToggle: (code) => vm.toggleWeekday(isStrength: true, code: code),
        ),

        const SizedBox(height: AppSpacing.md),
        Text('¿Qué días sales a correr?', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Elegidos: ${vm.runningWeekdays.length} días',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryText),
        ),
        const SizedBox(height: AppSpacing.sm),
        _WeekdayPickerRow(
          selected: vm.runningWeekdays,
          onToggle: (code) => vm.toggleWeekday(isStrength: false, code: code),
        ),

        const SizedBox(height: AppSpacing.md),
        Text('Franja horaria preferida', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: OnboardingLabels.trainingWindows.entries.map((entry) {
            return ChoiceChipCard(
              label: entry.value,
              selected: vm.preferredTrainingWindow == entry.key,
              onTap: () => vm.updateField(() => vm.preferredTrainingWindow = entry.key),
            );
          }).toList(),
        ),

        const SizedBox(height: AppSpacing.md),
        Text('Duración típica por sesión', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [30, 45, 60, 75, 90].map((minutes) {
            return ChoiceChipCard(
              label: '$minutes min',
              selected: vm.sessionDurationMinutes == minutes,
              onTap: () => vm.updateField(() => vm.sessionDurationMinutes = minutes),
            );
          }).toList(),
        ),

        const SizedBox(height: AppSpacing.lg),
        Text(
          'Sueño promedio: ${vm.avgSleepHours.toStringAsFixed(1)} horas / noche',
          style: textTheme.titleMedium,
        ),
        Slider(
          value: vm.avgSleepHours.clamp(4.0, 11.0),
          min: 4.0,
          max: 11.0,
          divisions: 14,
          activeColor: AppColors.primary,
          onChanged: (v) => vm.updateField(() => vm.avgSleepHours = v),
        ),
        Text(
          'Calidad habitual del descanso (${vm.sleepQuality}/5)',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: List.generate(5, (i) {
            final score = i + 1;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == 4 ? 0 : 6),
                child: ChoiceChipCard(
                  label: '$score',
                  selected: vm.sleepQuality == score,
                  onTap: () => vm.updateField(() => vm.sleepQuality = score),
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: AppSpacing.lg),
        Text('Actividad diaria / ocupación', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.occupationLevels.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SelectableOptionCard(
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              selected: vm.occupationActivityLevel == entry.key,
              onTap: () =>
                  vm.updateField(() => vm.occupationActivityLevel = entry.key),
            ),
          );
        }),

        const SizedBox(height: AppSpacing.md),
        Text('Enfoque nutricional básico', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: OnboardingLabels.nutritionFocuses.entries.map((entry) {
            return ChoiceChipCard(
              label: entry.value,
              selected: vm.nutritionFocus == entry.key,
              onTap: () => vm.updateField(() => vm.nutritionFocus = entry.key),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        LabeledTextField(
          label: 'Restricciones o alergias alimentarias (opcional)',
          controller: _dietController,
          hintText: 'Ej. Sin lácteos, vegetariano o ninguna',
          onChanged: (value) => vm.updateField(() => vm.dietaryRestrictions = value),
        ),
      ],
    );
  }
}

class _WeekdayPickerRow extends StatelessWidget {
  const _WeekdayPickerRow({
    required this.selected,
    required this.onToggle,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: OnboardingLabels.weekdays.map((day) {
        final isSelected = selected.contains(day.code);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: day.code == 'sun' ? 0 : 6),
            child: Semantics(
              selected: isSelected,
              button: true,
              label: day.fullLabel,
              child: Material(
                color: isSelected ? AppColors.primary : AppColors.cardLow,
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: InkWell(
                  onTap: () => onToggle(day.code),
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: Container(
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        day.shortLabel,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 14,
                              color: isSelected
                                  ? AppColors.onPrimary
                                  : AppColors.textPrimary,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
