import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../domain/models/onboarding_summary.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/inline_error_banner.dart';
import '../../core/widgets/selectable_option_card.dart';
import '../../onboarding/widgets/onboarding_labels.dart';

/// Editor avanzado opcional para reglas libres diarias, refuerzos y splits L-D combinables.
class WeeklyCustomizationScreen extends StatefulWidget {
  const WeeklyCustomizationScreen({
    super.key,
    this.initialConfig,
    this.returnOnly = false,
  });

  final WeeklyCustomConfig? initialConfig;
  final bool returnOnly;

  @override
  State<WeeklyCustomizationScreen> createState() =>
      _WeeklyCustomizationScreenState();
}

class _WeeklyCustomizationScreenState extends State<WeeklyCustomizationScreen> {
  final TextEditingController _rulesController = TextEditingController();
  late WeeklyCustomConfig _config;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig ?? const WeeklyCustomConfig();
    _rulesController.text = _config.customRulesNote ?? '';
    if (!widget.returnOnly && widget.initialConfig == null) {
      _loadRemote();
    }
  }

  Future<void> _loadRemote() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final repo = context.read<AthleteRepository>();
    final res = await repo.loadOnboardingWorkspace();
    if (!mounted) return;
    switch (res) {
      case Ok(:final value):
        setState(() {
          _config = value.summary.profile.weeklyCustomConfig;
          _rulesController.text = _config.customRulesNote ?? '';
          _loading = false;
        });
      case Error():
        setState(() {
          _loading = false;
          _error = 'No pudimos cargar tu configuración semanal.';
        });
    }
  }

  @override
  void dispose() {
    _rulesController.dispose();
    super.dispose();
  }

  WeeklyCustomConfig _buildSyncedConfig() {
    return _config.copyWith(
      customRulesNote: _rulesController.text.trim(),
      clearNote: _rulesController.text.trim().isEmpty,
    );
  }

  void _toggleAddon(String addonKey) {
    final next = List<String>.of(_config.dailyAddons);
    if (next.contains(addonKey)) {
      next.remove(addonKey);
    } else {
      next.add(addonKey);
    }
    setState(() {
      _config = _config.copyWith(dailyAddons: next);
    });
  }

  static const List<({String label, List<String> keys})> _generalMuscleSplits = [
    (label: 'Todo (Cuerpo completo)', keys: ['full_body']),
    (label: 'Piernas y Glúteos', keys: ['legs', 'glutes']),
    (label: 'Brazos y Hombros', keys: ['arms', 'shoulders']),
    (label: 'Pecho', keys: ['chest']),
    (label: 'Espalda', keys: ['back']),
    (label: 'Core y Rehab', keys: ['core', 'rehab']),
  ];

  void _toggleDayMuscleGroup(String dayCode, List<String> groupKeys) {
    final days = Map<String, WeeklyDayCustomConfig>.of(_config.days);
    final current = days[dayCode] ?? const WeeklyDayCustomConfig();
    final nextGroups = List<String>.of(current.muscleGroups);
    final isFullBody = groupKeys.length == 1 && groupKeys.first == 'full_body';
    final allSelected = groupKeys.every(nextGroups.contains);

    if (isFullBody) {
      if (allSelected) {
        nextGroups.remove('full_body');
      } else {
        nextGroups
          ..clear()
          ..add('full_body');
      }
    } else {
      nextGroups.remove('full_body');
      if (allSelected) {
        nextGroups.removeWhere(groupKeys.contains);
      } else {
        for (final key in groupKeys) {
          if (!nextGroups.contains(key)) nextGroups.add(key);
        }
      }
    }
    days[dayCode] = current.copyWith(muscleGroups: nextGroups);
    setState(() {
      _config = _config.copyWith(days: days);
    });
  }

  void _applyFullBodyPreset(List<String> targetDays) {
    final days = <String, WeeklyDayCustomConfig>{};
    for (final day in OnboardingLabels.weekdays) {
      final prev = _config.days[day.code] ?? const WeeklyDayCustomConfig();
      if (targetDays.contains(day.code)) {
        days[day.code] = prev.copyWith(muscleGroups: const ['full_body']);
      } else if (prev.runType != 'auto') {
        days[day.code] = prev.copyWith(muscleGroups: const []);
      }
    }
    setState(() {
      _config = _config.copyWith(days: days);
    });
  }

  void _clearAllDays() {
    setState(() {
      _config = _config.copyWith(days: const {});
    });
  }

  List<String> _summarizeDayGroups(List<String> groups) {
    final remaining = List<String>.of(groups);
    final labels = <String>[];
    for (final split in _generalMuscleSplits) {
      if (split.keys.every(remaining.contains)) {
        labels.add(split.label);
        remaining.removeWhere(split.keys.contains);
      }
    }
    for (final key in remaining) {
      labels.add(OnboardingLabels.customMuscleGroups[key] ?? key);
    }
    return labels;
  }

  void _setDayRunType(String dayCode, String runType) {
    final days = Map<String, WeeklyDayCustomConfig>.of(_config.days);
    final current = days[dayCode] ?? const WeeklyDayCustomConfig();
    days[dayCode] = current.copyWith(runType: runType);
    setState(() {
      _config = _config.copyWith(days: days);
    });
  }

  void _clearDay(String dayCode) {
    final days = Map<String, WeeklyDayCustomConfig>.of(_config.days);
    days.remove(dayCode);
    setState(() {
      _config = _config.copyWith(days: days);
    });
  }

  Future<void> _save({required bool regeneratePlan}) async {
    final finalConfig = _buildSyncedConfig();
    if (widget.returnOnly) {
      Navigator.of(context).pop<WeeklyCustomConfig>(finalConfig);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = context.read<AthleteRepository>();
    final patchRes = await repo.updateProfile(
      UserProfilePatch(weeklyCustomConfig: finalConfig),
    );
    if (!mounted) return;
    if (patchRes is Error<UserProfile>) {
      setState(() {
        _saving = false;
        _error = 'No pudimos guardar tus preferencias semanales.';
      });
      return;
    }

    if (regeneratePlan) {
      await repo.generatePlan(forceRegenerate: true);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop<bool>(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        title: const Text('Personalizar semana'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.sm,
                        AppSpacing.pageHorizontal,
                        AppSpacing.xl,
                      ),
                      children: [
                        if (_error != null) ...[
                          InlineErrorBanner(message: _error!),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        Text(
                          'Reglas libres para la IA',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Describe en tus palabras qué quieres mantener cada día o semana. La IA lo leerá y validará con guardrails médicos.',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: _rulesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Ej. Todos los días un poco de pierna y glúteo como rehabilitación de rodilla; brazos y pecho juntos el lunes.',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Refuerzos diarios rápidos (opcional)',
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ...OnboardingLabels.dailyAddons.entries.map((entry) {
                          final selected = _config.dailyAddons.contains(entry.key);
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppColors.primary,
                            value: selected,
                            title: Text(entry.value.title),
                            subtitle: Text(
                              entry.value.subtitle,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            onChanged: (_) => _toggleAddon(entry.key),
                          );
                        }),

                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Combina grupos y running por día (opcional)',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Deja un día sin marcar si prefieres que la IA lo organice sola. Usa "Todo" para cuerpo completo diario o dividido.',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.all_inclusive_rounded, size: 16, color: AppColors.primaryText),
                              label: const Text('Todo diario (L–D)', style: TextStyle(fontSize: 12)),
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(color: AppColors.border),
                              onPressed: () => _applyFullBodyPreset(
                                const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
                              ),
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.view_week_outlined, size: 16, color: AppColors.primaryText),
                              label: const Text('Todo dividido (L·X·V)', style: TextStyle(fontSize: 12)),
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(color: AppColors.border),
                              onPressed: () => _applyFullBodyPreset(
                                const ['mon', 'wed', 'fri'],
                              ),
                            ),
                            if (_config.days.isNotEmpty)
                              ActionChip(
                                label: const Text('Limpiar días', style: TextStyle(fontSize: 12)),
                                backgroundColor: AppColors.surface,
                                side: const BorderSide(color: AppColors.border),
                                onPressed: _clearAllDays,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        ...OnboardingLabels.weekdays.map((day) {
                          final dayCfg =
                              _config.days[day.code] ?? const WeeklyDayCustomConfig();
                          final summaryBits = <String>[
                            ..._summarizeDayGroups(dayCfg.muscleGroups),
                            if (dayCfg.runType != 'auto')
                              OnboardingLabels.customRunTypes[dayCfg.runType] ??
                                  dayCfg.runType,
                          ];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: Material(
                              color: AppColors.cardLow,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.card),
                                side: BorderSide(
                                  color: dayCfg.isCustomized
                                      ? AppColors.primary.withValues(alpha: 0.6)
                                      : AppColors.border,
                                ),
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                ),
                                child: ExpansionTile(
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 2,
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(
                                    14,
                                    0,
                                    14,
                                    14,
                                  ),
                                  title: Text(
                                    day.fullLabel,
                                    style: textTheme.titleSmall,
                                  ),
                                  subtitle: Text(
                                    summaryBits.isEmpty
                                        ? 'IA decide automáticamente'
                                        : summaryBits.join(' · '),
                                    style: textTheme.bodySmall?.copyWith(
                                      color: summaryBits.isEmpty
                                          ? AppColors.textMuted
                                          : AppColors.primaryText,
                                    ),
                                  ),
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'Grupos musculares / Fuerza',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: _generalMuscleSplits.map((split) {
                                        final selected = split.keys.every(
                                          dayCfg.muscleGroups.contains,
                                        );
                                        return ChoiceChipCard(
                                          label: split.label,
                                          selected: selected,
                                          onTap: () => _toggleDayMuscleGroup(
                                              day.code, split.keys),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 12),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'Tipo de Running',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: OnboardingLabels
                                          .customRunTypes.entries
                                          .map((entry) {
                                        return ChoiceChipCard(
                                          label: entry.value,
                                          selected: dayCfg.runType == entry.key,
                                          onTap: () => _setDayRunType(
                                              day.code, entry.key),
                                        );
                                      }).toList(),
                                    ),
                                    if (dayCfg.isCustomized) ...[
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: () => _clearDay(day.code),
                                          child: const Text(
                                              'Dejar que la IA decida'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      12,
                      AppSpacing.pageHorizontal,
                      16,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _saving
                                ? null
                                : () => _save(regeneratePlan: !widget.returnOnly),
                            child: Text(
                              _saving
                                  ? 'Guardando...'
                                  : widget.returnOnly
                                      ? 'Aplicar preferencias al onboarding'
                                      : 'Guardar y regenerar Mi Plan IA',
                            ),
                          ),
                        ),
                        if (!widget.returnOnly) ...[
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _save(regeneratePlan: false),
                            child: const Text('Solo guardar para próxima semana'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
