import 'package:flutter/material.dart';

import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_tokens.dart';
import '../../../core/widgets/labeled_text_field.dart';
import '../../../core/widgets/selectable_option_card.dart';
import '../../view_models/onboarding_view_model.dart';
import '../onboarding_labels.dart';

/// Paso 2: Motivación personal, objetivo principal, tono de guía y carreras A/B/C.
class StepMotivationSeason extends StatefulWidget {
  const StepMotivationSeason({super.key, required this.viewModel});

  final OnboardingViewModel viewModel;

  @override
  State<StepMotivationSeason> createState() => _StepMotivationSeasonState();
}

class _StepMotivationSeasonState extends State<StepMotivationSeason> {
  late final TextEditingController _whyController;
  final _raceNameController = TextEditingController();
  String _draftDistance = '10k';
  String _draftPriority = 'A';
  DateTime? _draftDate;
  bool _showRaceForm = false;

  @override
  void initState() {
    super.initState();
    _whyController = TextEditingController(text: widget.viewModel.trainingWhy);
  }

  @override
  void dispose() {
    _whyController.dispose();
    _raceNameController.dispose();
    super.dispose();
  }

  Future<void> _pickRaceDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _draftDate ?? now.add(const Duration(days: 60)),
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      helpText: 'Fecha estimada del evento',
    );
    if (picked != null) {
      setState(() => _draftDate = picked);
    }
  }

  Future<void> _saveRace() async {
    await widget.viewModel.addRaceEvent.execute((
      distance: _draftDistance,
      priority: _draftPriority,
      name: _raceNameController.text,
      date: _draftDate,
    ));
    if (!widget.viewModel.addRaceEvent.error) {
      _raceNameController.clear();
      setState(() {
        _draftDate = null;
        _showRaceForm = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Motivación y metas', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Saber por qué entrenas y cómo te gusta recibir indicaciones hace el plan mucho más tuyo.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('¿Cuál es tu objetivo principal?', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.goals.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SelectableOptionCard(
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              selected: vm.primaryGoal == entry.key,
              onTap: () => vm.updateField(() => vm.primaryGoal = entry.key),
            ),
          );
        }),

        const SizedBox(height: AppSpacing.md),
        LabeledTextField(
          label: '¿Por qué entrenas? (opcional)',
          controller: _whyController,
          hintText: 'Ej. Tener más energía y volver a correr sin dolor',
          onChanged: (value) => vm.updateField(() => vm.trainingWhy = value),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: OnboardingLabels.motivationPresets.map((preset) {
            return ChoiceChipCard(
              label: preset,
              selected: vm.trainingWhy.trim() == preset,
              onTap: () {
                _whyController.text = preset;
                vm.updateField(() => vm.trainingWhy = preset);
              },
            );
          }).toList(),
        ),

        const SizedBox(height: AppSpacing.lg),
        Text('¿Cómo prefieres que te hablemos?', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...OnboardingLabels.coachingTones.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SelectableOptionCard(
              title: entry.value.title,
              subtitle: entry.value.subtitle,
              selected: vm.coachingTone == entry.key,
              onTap: () => vm.updateField(() => vm.coachingTone = entry.key),
            ),
          );
        }),

        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: Text(
                'Carreras o retos de temporada',
                style: textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            TextButton.icon(
              onPressed: () => setState(() => _showRaceForm = !_showRaceForm),
              icon: Icon(
                _showRaceForm ? Icons.close : Icons.add,
                size: 18,
                color: AppColors.primaryText,
              ),
              label: Text(
                _showRaceForm ? 'Ocultar' : 'Añadir evento',
                style: const TextStyle(color: AppColors.primaryText),
              ),
            ),
          ],
        ),
        Text(
          'Opcional. Puedes combinar una meta principal (A) y carreras preparatorias (B o C).',
          style: textTheme.bodyMedium?.copyWith(fontSize: 12.5, color: AppColors.textMuted),
        ),

        if (_showRaceForm) ...[
          const SizedBox(height: AppSpacing.sm),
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
                LabeledTextField(
                  label: 'Nombre del evento (opcional)',
                  controller: _raceNameController,
                  hintText: 'Ej. Media Maratón de Lima',
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Distancia',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: OnboardingLabels.raceDistances.entries
                      .where((e) => e.key != 'none')
                      .map((entry) {
                    return ChoiceChipCard(
                      label: entry.value,
                      selected: _draftDistance == entry.key,
                      onTap: () => setState(() => _draftDistance = entry.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Prioridad en tu temporada',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: OnboardingLabels.racePriorities.entries.map((entry) {
                    return ChoiceChipCard(
                      label: entry.value,
                      selected: _draftPriority == entry.key,
                      onTap: () => setState(() => _draftPriority = entry.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickRaceDate,
                        icon: const Icon(Icons.event_outlined, size: 18),
                        label: Text(
                          _draftDate != null
                              ? OnboardingLabels.formatDateShort(_draftDate!)
                              : 'Elegir fecha',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: vm.addRaceEvent.running ? null : _saveRace,
                        child: Text(vm.addRaceEvent.running ? 'Guardando...' : 'Guardar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        if (vm.raceEvents.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          ...vm.raceEvents.map((race) {
            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF231814),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Text(
                      race.priority,
                      style: textTheme.labelMedium?.copyWith(color: AppColors.primaryText),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          race.eventName?.isNotEmpty == true
                              ? race.eventName!
                              : OnboardingLabels.raceTitle(race.distance),
                          style: textTheme.titleMedium,
                        ),
                        Text(
                          '${OnboardingLabels.raceTitle(race.distance)}'
                          '${race.eventDate != null ? ' · ${OnboardingLabels.formatDateShort(race.eventDate!)}' : ''}',
                          style: textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar evento',
                    onPressed: vm.removeRaceEvent.running
                        ? null
                        : () => vm.removeRaceEvent.execute(race.id),
                    icon: const Icon(Icons.delete_outline, color: AppColors.textMuted),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}
