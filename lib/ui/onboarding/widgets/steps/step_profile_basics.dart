import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/selectable_option_card.dart';
import '../../view_models/onboarding_view_model.dart';
import '../onboarding_labels.dart';

/// Paso 1: Datos básicos, unidades, medidas corporales y altitud aproximada.
class StepProfileBasics extends StatefulWidget {
  const StepProfileBasics({super.key, required this.viewModel});

  final OnboardingViewModel viewModel;

  @override
  State<StepProfileBasics> createState() => _StepProfileBasicsState();
}

class _StepProfileBasicsState extends State<StepProfileBasics> {
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late final TextEditingController _altitudeController;

  static const double _cmPerInch = 2.54;
  static const double _kgPerLb = 0.45359237;

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController();
    _weightController = TextEditingController();
    _altitudeController = TextEditingController();
    _syncControllersFromVm();
  }

  void _syncControllersFromVm() {
    final vm = widget.viewModel;
    final isImperial = vm.preferredUnits == 'imperial';

    if (vm.heightCm != null) {
      final value = isImperial ? vm.heightCm! / _cmPerInch : vm.heightCm!;
      _heightController.text = value.toStringAsFixed(isImperial ? 1 : 0);
    } else {
      _heightController.clear();
    }

    if (vm.weightKg != null) {
      final value = isImperial ? vm.weightKg! / _kgPerLb : vm.weightKg!;
      _weightController.text = value.toStringAsFixed(1);
    } else {
      _weightController.clear();
    }

    _altitudeController.text = vm.cityAltitudeMeters.toString();
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _altitudeController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final vm = widget.viewModel;
    final now = DateTime.now();
    final maxDate = DateTime(now.year - 13, now.month, now.day);
    final initial = vm.birthDate ?? DateTime(now.year - 28, 1, 1);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(maxDate) ? maxDate : initial,
      firstDate: DateTime(1935),
      lastDate: maxDate,
      helpText: 'Selecciona tu fecha de nacimiento',
    );
    if (picked != null) {
      vm.updateField(() => vm.birthDate = picked);
    }
  }

  void _onUnitsChanged(String nextUnits) {
    final vm = widget.viewModel;
    if (vm.preferredUnits == nextUnits) return;
    vm.updateField(() => vm.preferredUnits = nextUnits);
    _syncControllersFromVm();
  }

  void _onHeightChanged(String raw) {
    final parsed = double.tryParse(raw.replaceAll(',', '.').trim());
    final vm = widget.viewModel;
    vm.updateField(() {
      if (parsed == null) {
        vm.heightCm = null;
      } else {
        vm.heightCm = vm.preferredUnits == 'imperial' ? parsed * _cmPerInch : parsed;
      }
    });
  }

  void _onWeightChanged(String raw) {
    final parsed = double.tryParse(raw.replaceAll(',', '.').trim());
    final vm = widget.viewModel;
    vm.updateField(() {
      if (parsed == null) {
        vm.weightKg = null;
      } else {
        vm.weightKg = vm.preferredUnits == 'imperial' ? parsed * _kgPerLb : parsed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final textTheme = Theme.of(context).textTheme;
    final isImperial = vm.preferredUnits == 'imperial';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sobre ti', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Cuéntanos lo básico para ajustar ritmos, cargas y unidades a tu día a día.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        Text(
          'Sistema de medidas',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: ChoiceChipCard(
                label: 'Métrico (kg, cm)',
                selected: !isImperial,
                onTap: () => _onUnitsChanged('metric'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ChoiceChipCard(
                label: 'Imperial (lb, in)',
                selected: isImperial,
                onTap: () => _onUnitsChanged('imperial'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        Row(
          children: [
            Expanded(
              child: _NumericInputField(
                label: isImperial ? 'Estatura (in)' : 'Estatura (cm)',
                controller: _heightController,
                hintText: isImperial ? 'Ej. 68' : 'Ej. 173',
                onChanged: _onHeightChanged,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _NumericInputField(
                label: isImperial ? 'Peso actual (lb)' : 'Peso actual (kg)',
                controller: _weightController,
                hintText: isImperial ? 'Ej. 160' : 'Ej. 72.5',
                onChanged: _onWeightChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        Text(
          'Fecha de nacimiento (opcional)',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.cardLow,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: InkWell(
            onTap: _pickBirthDate,
            borderRadius: BorderRadius.circular(AppRadius.control),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cake_outlined,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      vm.birthDate != null
                          ? '${OnboardingLabels.formatDateShort(vm.birthDate!)} · ${_ageYears(vm.birthDate!)} años'
                          : 'Toca para elegir tu fecha',
                      style: textTheme.bodyLarge?.copyWith(
                        fontSize: 15,
                        color: vm.birthDate != null
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        Text(
          'Sexo biológico (opcional)',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: OnboardingLabels.biologicalSex.entries.map((entry) {
            return ChoiceChipCard(
              label: entry.value,
              selected: vm.biologicalSex == entry.key,
              onTap: () => vm.updateField(() => vm.biologicalSex = entry.key),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),

        Text(
          '¿A qué altura entrenas normalmente?',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Sirve para estimar tu esfuerzo respiratorio al correr.',
          style: textTheme.bodyMedium?.copyWith(
            fontSize: 12.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            ChoiceChipCard(
              label: 'Nivel del mar (0 m)',
              selected: vm.cityAltitudeMeters == 0,
              onTap: () {
                vm.updateField(() => vm.cityAltitudeMeters = 0);
                _altitudeController.text = '0';
              },
            ),
            ChoiceChipCard(
              label: 'Media (1,000 m)',
              selected: vm.cityAltitudeMeters == 1000,
              onTap: () {
                vm.updateField(() => vm.cityAltitudeMeters = 1000);
                _altitudeController.text = '1000';
              },
            ),
            ChoiceChipCard(
              label: 'Altura (2,800 m)',
              selected: vm.cityAltitudeMeters == 2800,
              onTap: () {
                vm.updateField(() => vm.cityAltitudeMeters = 2800);
                _altitudeController.text = '2800';
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LabeledTextField(
          label: 'Altitud exacta en metros (si la conoces)',
          controller: _altitudeController,
          hintText: 'Ej. 2850',
          keyboardType: TextInputType.number,
          onChanged: (raw) {
            final parsed = int.tryParse(raw.trim());
            if (parsed != null && parsed >= -500 && parsed <= 6000) {
              vm.updateField(() => vm.cityAltitudeMeters = parsed);
            }
          },
          suffixIcon: IconButton(
            tooltip: 'Reiniciar a 0 m',
            icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
            onPressed: () {
              vm.updateField(() => vm.cityAltitudeMeters = 0);
              _altitudeController.text = '0';
            },
          ),
        ),
      ],
    );
  }

  int _ageYears(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age -= 1;
    }
    return age;
  }
}

class _NumericInputField extends StatelessWidget {
  const _NumericInputField({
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
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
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
