import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/api_config.dart';
import '../../../data/repositories/athlete_repository.dart';
import '../../../domain/models/training_plan.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/inline_error_banner.dart';

/// Explorador libre del catálogo completo de ejercicios (`GET /catalogs/exercises`).
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key});

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  static const List<({String key, String label})> _filters = [
    (key: 'all', label: 'Todos'),
    (key: 'pecho', label: 'Pecho'),
    (key: 'espalda', label: 'Espalda'),
    (key: 'hombros', label: 'Hombros'),
    (key: 'brazos', label: 'Brazos'),
    (key: 'piernas', label: 'Piernas'),
    (key: 'gluteos', label: 'Glúteos'),
    (key: 'core', label: 'Core'),
    (key: 'mobility', label: 'Movilidad'),
    (key: 'rehab', label: 'Rehab'),
    (key: 'cardio', label: 'Cuerda / Cardio'),
  ];

  final TextEditingController _searchController = TextEditingController();
  List<PlanExerciseRef> _allExercises = const [];
  String _selectedFilter = 'all';
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadExercises() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await context.read<AthleteRepository>().listExercises();
    if (!mounted) return;
    switch (res) {
      case Ok(:final value):
        setState(() {
          _allExercises = value;
          _loading = false;
        });
      case Error():
        setState(() {
          _loading = false;
          _error = 'No pudimos cargar el catálogo de ejercicios.';
        });
    }
  }

  List<PlanExerciseRef> get _filteredExercises {
    final q = _query.trim().toLowerCase();
    return _allExercises.where((ex) {
      if (_selectedFilter != 'all') {
        if (_selectedFilter == 'mobility') {
          if (!ex.libraryCategories.contains('mobility')) return false;
        } else if (_selectedFilter == 'rehab') {
          if (!ex.rehabilitation &&
              !ex.libraryCategories.any((c) => c.startsWith('rehab_'))) {
            return false;
          }
        } else if (_selectedFilter == 'cardio') {
          if ((ex.muscleGroup ?? '') != 'cardio' &&
              !ex.libraryCategories.contains('cardio')) {
            return false;
          }
        } else if ((ex.muscleGroup ?? '').toLowerCase() != _selectedFilter) {
          return false;
        }
      }

      if (q.isEmpty) return true;
      return ex.name.toLowerCase().contains(q) ||
          ex.slug.toLowerCase().contains(q) ||
          ex.primaryMuscles.any((m) => m.toLowerCase().contains(q));
    }).toList();
  }

  void _openExerciseDetail(PlanExerciseRef ex) {
    final mediaPath = ex.mediaPath;
    final fullMediaUrl =
        (mediaPath != null && mediaPath.isNotEmpty) ? '${ApiConfig.baseUrl}$mediaPath' : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(ex.name, style: Theme.of(ctx).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _LibPill(
                    label: 'Nv ${ex.progressionLevel}',
                    color: AppColors.primaryText,
                  ),
                  _LibPill(
                    label: 'Impacto ${_impactLabel(ex.impactLevel)}',
                    color: ex.impactLevel == 'high'
                        ? AppColors.warning
                        : AppColors.textSecondary,
                  ),
                  if (ex.rehabilitation)
                    const _LibPill(label: 'Rehab', color: AppColors.success),
                ],
              ),
              if (fullMediaUrl != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 210,
                    width: double.infinity,
                    color: AppColors.mediaStage,
                    child: Transform.scale(
                      scale: 1.38,
                      alignment: const Alignment(0, -0.02),
                      child: Image.network(
                        fullMediaUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(
                            Icons.fitness_center_rounded,
                            size: 40,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (ex.primaryMuscles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Músculos: ${ex.primaryMuscles.join(', ')}',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
              if (ex.description != null && ex.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(ex.description!, style: Theme.of(ctx).textTheme.bodyMedium),
              ],
              if (ex.cues != null && ex.cues!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                _DetailNote(
                  title: 'Técnica clave',
                  body: ex.cues!,
                  color: AppColors.primaryText,
                ),
              ],
              if (ex.commonMistakes != null && ex.commonMistakes!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                _DetailNote(
                  title: 'Errores frecuentes',
                  body: ex.commonMistakes!,
                  color: AppColors.secondary,
                ),
              ],
              if (ex.safetyNotes != null && ex.safetyNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                _DetailNote(
                  title: 'Seguridad',
                  body: ex.safetyNotes!,
                  color: AppColors.success,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _impactLabel(String level) {
    return switch (level.toLowerCase()) {
      'low' => 'bajo',
      'moderate' => 'moderado',
      'high' => 'alto',
      _ => level,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visible = _filteredExercises;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        title: const Text('Biblioteca de ejercicios'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _query = val),
                decoration: InputDecoration(
                  hintText: 'Buscar por ejercicio o músculo...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Limpiar búsqueda',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final selected = _selectedFilter == filter.key;
                  return ChoiceChip(
                    label: Text(filter.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedFilter = filter.key),
                    selectedColor: AppColors.primary.withValues(alpha: 0.22),
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primaryText : AppColors.textSecondary,
                    ),
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                  );
                },
              ),
            ),
            if (!_loading && _error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Mostrando ${visible.length} de ${_allExercises.length} ejercicios',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _error != null
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              InlineErrorBanner(message: _error!),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadExercises,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        )
                      : visible.isEmpty
                          ? Center(
                              child: Text(
                                'Sin resultados para tu búsqueda.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: visible.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final ex = visible[index];
                                final mediaPath = ex.mediaPath;
                                final fullMediaUrl =
                                    (mediaPath != null && mediaPath.isNotEmpty)
                                        ? '${ApiConfig.baseUrl}$mediaPath'
                                        : null;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(AppRadius.card),
                                  onTap: () => _openExerciseDetail(ex),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardLow,
                                      borderRadius: BorderRadius.circular(AppRadius.card),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Container(
                                            width: 72,
                                            height: 72,
                                            color: AppColors.mediaStage,
                                            child: fullMediaUrl != null
                                                ? Transform.scale(
                                                    scale: 1.38,
                                                    alignment: const Alignment(0, -0.02),
                                                    child: Image.network(
                                                      fullMediaUrl,
                                                      fit: BoxFit.contain,
                                                      errorBuilder: (_, _, _) => const Icon(
                                                        Icons.fitness_center_rounded,
                                                        color: AppColors.primary,
                                                      ),
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.fitness_center_rounded,
                                                    color: AppColors.primary,
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                ex.name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.titleSmall,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                ex.primaryMuscles.isNotEmpty
                                                    ? ex.primaryMuscles.join(', ')
                                                    : (ex.muscleGroup ?? 'General'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodySmall?.copyWith(
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Nv ${ex.progressionLevel} · Impacto ${_impactLabel(ex.impactLevel)}',
                                                style: textTheme.labelMedium?.copyWith(
                                                  fontSize: 11,
                                                  color: AppColors.primaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: AppColors.textMuted,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibPill extends StatelessWidget {
  const _LibPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardHigh,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _DetailNote extends StatelessWidget {
  const _DetailNote({
    required this.title,
    required this.body,
    required this.color,
  });

  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
          const SizedBox(height: 4),
          Text(body, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
