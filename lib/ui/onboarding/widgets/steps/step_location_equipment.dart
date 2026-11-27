import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/widgets/selectable_option_card.dart';
import '../../../../domain/models/onboarding_summary.dart';
import '../../view_models/onboarding_view_model.dart';
import '../onboarding_labels.dart';

/// Paso 3: Lugar donde entrena y equipamiento disponible del catálogo.
class StepLocationEquipment extends StatelessWidget {
  const StepLocationEquipment({super.key, required this.viewModel});

  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final grouped = <String, List<EquipmentItem>>{};
    for (final item in viewModel.equipmentCatalog) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Espacio y equipo', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Solo te propondremos ejercicios que realmente puedas hacer con lo que tienes.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('¿Dónde sueles entrenar?', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.locations.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SelectableOptionCard(
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              selected: viewModel.trainingLocation == entry.key,
              onTap: () =>
                  viewModel.updateField(() => viewModel.trainingLocation = entry.key),
            ),
          );
        }),

        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('¿Con qué equipo cuentas?', style: textTheme.titleMedium),
            Text(
              '${viewModel.selectedEquipmentIds.length} elegidos',
              style: textTheme.labelMedium?.copyWith(color: AppColors.primaryText),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            ChoiceChipCard(
              label: 'Solo mi cuerpo',
              selected: false,
              onTap: viewModel.selectBodyweightOnly,
            ),
            ChoiceChipCard(
              label: 'Gimnasio básico',
              selected: false,
              onTap: viewModel.selectBasicGymPreset,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        ...grouped.entries.map((entry) {
          final categoryTitle =
              OnboardingLabels.equipmentCategories[entry.key] ?? entry.key;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoryTitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: entry.value.map((item) {
                    return ChoiceChipCard(
                      label: item.name,
                      selected: viewModel.selectedEquipmentIds.contains(item.id),
                      onTap: () => viewModel.toggleEquipment(item.id),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
