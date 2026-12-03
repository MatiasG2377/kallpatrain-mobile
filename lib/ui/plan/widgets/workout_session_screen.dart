import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../config/api_config.dart';
import '../../../data/repositories/athlete_repository.dart';
import '../../../domain/models/training_plan.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../view_models/plan_view_model.dart';

/// Reproductor guiado de sesión: avanza ejercicio por ejercicio y serie por serie
/// con animación HyperFrames `.webp`, temporizador de descanso y cierre con RPE/dolor.
class WorkoutSessionScreen extends StatefulWidget {
  const WorkoutSessionScreen({
    super.key,
    required this.session,
    this.initialExerciseIndex = 0,
    this.onSubmitFeedback,
  });

  final TrainingSession session;
  final int initialExerciseIndex;
  final Future<void> Function(SessionFeedbackInput input)? onSubmitFeedback;

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  late int _currentIndex;
  late final Map<int, List<bool>> _completedSets;
  late final Map<int, List<String?>> _setActuals;

  Timer? _elapsedTimer;
  Timer? _restTimer;
  int _elapsedSeconds = 0;
  int _restRemainingSeconds = 0;
  int _restTotalSeconds = 0;
  int _mediaRetryNonce = 0;

  bool _showSummary = false;
  bool _submitting = false;
  String? _submitError;

  late int _rpe;
  late int _painLevel;
  late String _nextIntensity;
  final TextEditingController _notesController = TextEditingController();

  late final List<TrainingSessionItem> _items;

  @override
  void initState() {
    super.initState();
    _items = List<TrainingSessionItem>.of(widget.session.items);
    final maxIdx = _items.isEmpty ? 0 : _items.length - 1;
    _currentIndex = widget.initialExerciseIndex.clamp(0, maxIdx);
    _completedSets = {
      for (var i = 0; i < _items.length; i++)
        i: List<bool>.filled(_items[i].sets.clamp(1, 20), false),
    };
    _setActuals = {
      for (var i = 0; i < _items.length; i++)
        i: List<String?>.filled(_items[i].sets.clamp(1, 20), null),
    };
    _showSummary = _items.isEmpty;

    _rpe = widget.session.athleteRpe ?? widget.session.targetRpe;
    _painLevel = widget.session.athletePainLevel ?? 0;
    _nextIntensity = widget.session.athleteNextIntensity ?? 'maintain';
    _notesController.text = widget.session.athleteNotes ?? '';

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _showSummary) return;
      setState(() => _elapsedSeconds += 1);
    });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _notesController.dispose();
    super.dispose();
  }

  int get _totalSetsCount =>
      _completedSets.values.fold<int>(0, (sum, list) => sum + list.length);

  int get _doneSetsCount => _completedSets.values
      .fold<int>(0, (sum, list) => sum + list.where((v) => v).length);

  bool _isExerciseDone(int index) {
    final sets = _completedSets[index];
    return sets != null && sets.isNotEmpty && sets.every((v) => v);
  }

  void _startRest(int seconds) {
    _restTimer?.cancel();
    if (seconds <= 0) {
      setState(() {
        _restRemainingSeconds = 0;
        _restTotalSeconds = 0;
      });
      return;
    }
    setState(() {
      _restTotalSeconds = seconds;
      _restRemainingSeconds = seconds;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_restRemainingSeconds <= 1) {
        timer.cancel();
        HapticFeedback.mediumImpact();
        setState(() => _restRemainingSeconds = 0);
      } else {
        setState(() => _restRemainingSeconds -= 1);
      }
    });
  }

  void _adjustRest(int deltaSeconds) {
    if (_restRemainingSeconds <= 0) return;
    HapticFeedback.selectionClick();
    final next = (_restRemainingSeconds + deltaSeconds).clamp(0, 300);
    setState(() {
      _restRemainingSeconds = next;
      if (next > _restTotalSeconds) _restTotalSeconds = next;
      if (next == 0) _restTimer?.cancel();
    });
  }

  void _skipRest() {
    if (_restRemainingSeconds > 0) {
      HapticFeedback.selectionClick();
    }
    _restTimer?.cancel();
    setState(() => _restRemainingSeconds = 0);
  }

  void _toggleSet(int exerciseIndex, int setIndex) {
    final list = _completedSets[exerciseIndex];
    if (list == null || setIndex < 0 || setIndex >= list.length) return;
    final nextVal = !list[setIndex];
    HapticFeedback.lightImpact();
    setState(() {
      list[setIndex] = nextVal;
    });
    if (nextVal) {
      final rest = _items[exerciseIndex].restSeconds;
      final isLastExercise = exerciseIndex == _items.length - 1;
      final allDoneNow = list.every((v) => v);
      if (rest > 0 && !(isLastExercise && allDoneNow)) {
        _startRest(rest);
      }
    }
  }

  Future<void> _editSetActual(int exerciseIndex, int setIndex) async {
    final controller = TextEditingController(
      text: _setActuals[exerciseIndex]?[setIndex] ?? '',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Serie ${setIndex + 1} · Registro'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Peso / reps logradas',
            hintText: 'Ej. 20 kg × 10 (meta: ${_items[exerciseIndex].prescription})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      setState(() {
        _setActuals[exerciseIndex]?[setIndex] = result.isEmpty ? null : result;
      });
    }
  }

  void _precacheNextMedia(int currentIdx) {
    if (!mounted || currentIdx + 1 >= _items.length) return;
    final nextPath = _items[currentIdx + 1].exercise?.mediaPath;
    if (nextPath == null || nextPath.isEmpty) return;
    precacheImage(NetworkImage('${ApiConfig.baseUrl}$nextPath'), context);
  }

  void _completeNextSetOrAdvance() {
    if (_items.isEmpty) {
      setState(() => _showSummary = true);
      return;
    }
    final list = _completedSets[_currentIndex]!;
    final nextUnchecked = list.indexWhere((v) => !v);
    if (nextUnchecked != -1) {
      HapticFeedback.lightImpact();
      setState(() {
        list[nextUnchecked] = true;
      });
      final allDoneNow = list.every((v) => v);
      final rest = _items[_currentIndex].restSeconds;
      final isLastExercise = _currentIndex == _items.length - 1;

      if (allDoneNow) {
        HapticFeedback.mediumImpact();
        if (isLastExercise) {
          _skipRest();
          setState(() => _showSummary = true);
        } else {
          if (rest > 0) _startRest(rest);
          setState(() => _currentIndex += 1);
          _precacheNextMedia(_currentIndex);
        }
      } else if (rest > 0) {
        _startRest(rest);
      }
      return;
    }

    // Todas las series del ejercicio actual están completas -> pasar al siguiente
    HapticFeedback.selectionClick();
    if (_currentIndex < _items.length - 1) {
      _skipRest();
      setState(() => _currentIndex += 1);
      _precacheNextMedia(_currentIndex);
    } else {
      _skipRest();
      setState(() => _showSummary = true);
    }
  }

  void _goToExercise(int index) {
    if (index < 0 || index >= _items.length) return;
    setState(() {
      _showSummary = false;
      _currentIndex = index;
    });
  }

  Future<bool> _confirmExit() async {
    if (_doneSetsCount == 0 || _showSummary) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('¿Salir del entrenamiento?'),
        content: Text(
          'Llevas $_doneSetsCount de $_totalSetsCount series completadas. Si sales ahora no se guardará el check-in de la sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Seguir entrenando'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  List<Map<String, dynamic>> _buildSetLogs() {
    final logs = <Map<String, dynamic>>[];
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final doneList = _completedSets[i] ?? const <bool>[];
      final actuals = _setActuals[i] ?? const <String?>[];
      for (var sIdx = 0; sIdx < doneList.length; sIdx++) {
        final rawActual = sIdx < actuals.length ? actuals[sIdx] : null;
        if (!doneList[sIdx] && (rawActual == null || rawActual.trim().isEmpty)) {
          continue;
        }
        double? weightKg;
        int? repsCompleted;
        String? note;
        if (rawActual != null && rawActual.trim().isNotEmpty) {
          final text = rawActual.trim();
          final pairMatch = RegExp(
            r'(\d+(?:[.,]\d+)?)\s*(?:kg)?\s*[x×]\s*(\d+)',
            caseSensitive: false,
          ).firstMatch(text);
          if (pairMatch != null) {
            weightKg = double.tryParse(pairMatch.group(1)!.replaceAll(',', '.'));
            repsCompleted = int.tryParse(pairMatch.group(2)!);
          } else {
            final singleInt = int.tryParse(text);
            if (singleInt != null) {
              repsCompleted = singleInt;
            } else {
              note = text;
            }
          }
        }
        logs.add({
          'session_item_id': item.id,
          'set_number': sIdx + 1,
          'reps_completed': ?repsCompleted,
          'weight_kg': ?weightKg,
          'notes': ?note,
        });
      }
    }
    return logs;
  }

  Future<void> _submitSession() async {
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    final setLogs = _buildSetLogs();
    final SessionFeedbackInput input = (
      sessionId: widget.session.id,
      status: 'completed',
      rpe: _rpe,
      painLevel: _painLevel,
      nextIntensity: _nextIntensity,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      setLogs: setLogs.isEmpty ? null : setLogs,
    );
    try {
      if (widget.onSubmitFeedback != null) {
        await widget.onSubmitFeedback!(input);
      } else {
        await context.read<AthleteRepository>().submitSessionFeedback(
              input.sessionId,
              status: input.status,
              rpe: input.rpe,
              painLevel: input.painLevel,
              nextIntensity: input.nextIntensity,
              notes: input.notes,
              setLogs: input.setLogs,
            );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  Future<void> _openSwapExerciseSheet(TrainingSessionItem item) async {
    final repo = context.read<AthleteRepository>();
    final res = await showModalBottomSheet<TrainingSessionItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => FutureBuilder<Result<List<PlanExerciseRef>>>(
        future: repo.listItemAlternatives(item.id),
        builder: (ctx, snap) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cambiar por alternativa segura',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                if (snap.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (snap.data case Ok(:final value))
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: value.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final alt = value[idx];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          tileColor: AppColors.cardLow,
                          title: Text(alt.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            alt.primaryMuscles.isNotEmpty
                                ? alt.primaryMuscles.join(', ')
                                : 'Nv ${alt.progressionLevel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.swap_horiz_rounded, color: AppColors.primaryText),
                          onTap: () async {
                            final sub = await repo.substituteSessionItem(item.id, alt.id);
                            if (ctx.mounted && sub is Ok<TrainingSessionItem>) {
                              Navigator.of(ctx).pop(sub.value);
                            }
                          },
                        );
                      },
                    ),
                  )
                else
                  const Text('No pudimos cargar alternativas en este momento.'),
              ],
            ),
          );
        },
      ),
    );

    if (res != null && mounted) {
      HapticFeedback.mediumImpact();
      setState(() {
        _items[_currentIndex] = res;
        _completedSets[_currentIndex] = List<bool>.filled(res.sets.clamp(1, 20), false);
        _setActuals[_currentIndex] = List<String?>.filled(res.sets.clamp(1, 20), null);
      });
    }
  }

  void _openExerciseGuideSheet(TrainingSessionItem item) {
    final ex = item.exercise;
    if (ex == null) return;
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
          16,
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
              if (ex.description != null && ex.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(ex.description!, style: Theme.of(ctx).textTheme.bodyMedium),
              ],
              if (ex.cues != null && ex.cues!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                _GuideBlock(
                  icon: Icons.check_circle_outline,
                  color: AppColors.primaryText,
                  title: 'Cues técnicos',
                  body: ex.cues!,
                ),
              ],
              if (ex.commonMistakes != null && ex.commonMistakes!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                _GuideBlock(
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.secondary,
                  title: 'Errores frecuentes',
                  body: ex.commonMistakes!,
                ),
              ],
              if (ex.safetyNotes != null && ex.safetyNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                _GuideBlock(
                  icon: Icons.health_and_safety_outlined,
                  color: AppColors.success,
                  title: 'Seguridad',
                  body: ex.safetyNotes!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatClock(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  static String _blockLabel(String blockType) {
    return switch (blockType.toLowerCase()) {
      'ramp' => 'CALENTAMIENTO ARTICULAR',
      'main' => 'BLOQUE PRINCIPAL',
      'accessory' => 'ACCESORIO',
      'rehab' => 'REHAB / MOVILIDAD',
      'cardio' => 'CARDIO',
      'core' => 'CORE',
      _ => blockType.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final allow = await _confirmExit();
        if (allow && context.mounted) {
          Navigator.of(context).pop(false);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.canvas,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'Salir de la sesión',
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              final allow = await _confirmExit();
              if (allow && context.mounted) {
                Navigator.of(context).pop(false);
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(fontSize: 15),
              ),
              Text(
                _showSummary
                    ? 'Resumen de sesión · ${_formatClock(_elapsedSeconds)}'
                    : 'Ejercicio ${_currentIndex + 1} de ${_items.length} · ${_formatClock(_elapsedSeconds)}',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          actions: [
            if (!_showSummary && _items.isNotEmpty)
              TextButton(
                onPressed: () {
                  _skipRest();
                  setState(() => _showSummary = true);
                },
                child: const Text(
                  'Finalizar',
                  style: TextStyle(color: AppColors.primaryText),
                ),
              ),
          ],
        ),
        body: _showSummary
            ? _buildSummaryView(textTheme)
            : _buildPlayerView(textTheme),
      ),
    );
  }

  Widget _buildPlayerView(TextTheme textTheme) {
    final item = _items[_currentIndex];
    final ex = item.exercise;
    final setsList = _completedSets[_currentIndex]!;
    final doneInEx = setsList.where((v) => v).length;
    final allInExDone = doneInEx == setsList.length;
    final isLastExercise = _currentIndex == _items.length - 1;
    final nextItem = !isLastExercise ? _items[_currentIndex + 1] : null;
    final mediaPath = ex?.mediaPath;
    final fullMediaUrl =
        (mediaPath != null && mediaPath.isNotEmpty) ? '${ApiConfig.baseUrl}$mediaPath' : null;

    return Column(
      children: [
        // Barra de pasos de la sesión (tappable ≥44dp para saltar entre ejercicios)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(_items.length, (idx) {
              final isCurrent = idx == _currentIndex;
              final isDone = _isExerciseDone(idx);
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: isCurrent,
                  label: 'Ejercicio ${idx + 1} de ${_items.length}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _goToExercise(idx);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: isDone
                              ? AppColors.success
                              : isCurrent
                                  ? AppColors.primary
                                  : AppColors.cardHigh,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        // Banner de descanso activo
        if (_restRemainingSeconds > 0)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_outlined, color: AppColors.primaryText, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'Descanso: ${_formatClock(_restRemainingSeconds)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => _adjustRest(-15),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('-15s'),
                    ),
                    TextButton(
                      onPressed: () => _adjustRest(15),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('+15s'),
                    ),
                    TextButton(
                      onPressed: _skipRest,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: AppColors.primaryText,
                      ),
                      child: const Text('Saltar'),
                    ),
                  ],
                ),
              ],
            ),
          ),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              // Badges de bloque y nivel
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _StatusPill(
                    label: _blockLabel(item.blockType),
                    color: AppColors.primaryText,
                    bgColor: AppColors.cardHigh,
                  ),
                  if (ex != null)
                    _StatusPill(
                      label: 'Nv ${ex.progressionLevel}${ex.variantLabel != null ? ' · ${ex.variantLabel}' : ''}',
                      color: AppColors.textSecondary,
                      bgColor: AppColors.surface,
                    ),
                  if (ex?.isUnilateral == true)
                    const _StatusPill(
                      label: 'Por lado',
                      color: AppColors.secondary,
                      bgColor: AppColors.surface,
                    ),
                  if (ex?.rehabilitation == true)
                    _StatusPill(
                      label: ex!.rehabilitationPhase != null
                          ? 'Rehab F${ex.rehabilitationPhase}'
                          : 'Rehab',
                      color: AppColors.success,
                      bgColor: AppColors.success.withValues(alpha: 0.14),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Título del ejercicio + botón técnica
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      ex?.name ?? 'Ejercicio guiado',
                      style: textTheme.headlineSmall?.copyWith(fontSize: 21),
                    ),
                  ),
                  if (ex != null) ...[
                    IconButton(
                      tooltip: 'Cambiar ejercicio',
                      onPressed: () => _openSwapExerciseSheet(item),
                      icon: const Icon(
                        Icons.swap_horiz_rounded,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Técnica, errores y seguridad',
                      onPressed: () => _openExerciseGuideSheet(item),
                      icon: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ],
              ),

              if (ex != null && ex.primaryMuscles.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Objetivo: ${ex.primaryMuscles.join(', ')}${ex.emphasisRegion != null ? ' (${ex.emphasisRegion})' : ''}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),

              // Showcase de animación HyperFrames .webp adaptativo a portrait y landscape
              Container(
                height: (MediaQuery.sizeOf(context).height * 0.30).clamp(160.0, 260.0),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.mediaStage,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (fullMediaUrl != null)
                      ClipRect(
                        child: Transform.scale(
                          scale: 1.38,
                          alignment: const Alignment(0, -0.02),
                          child: Image.network(
                            fullMediaUrl,
                            key: ValueKey('$fullMediaUrl-$_mediaRetryNonce'),
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.primary,
                                ),
                              );
                            },
                            errorBuilder: (_, _, _) => _MediaPlaceholder(
                              name: ex?.name ?? 'Ejercicio',
                              onRetry: () => setState(() => _mediaRetryNonce += 1),
                            ),
                          ),
                        ),
                      )
                    else
                      _MediaPlaceholder(name: ex?.name ?? 'Ejercicio'),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: InkWell(
                        onTap: ex != null ? () => _openExerciseGuideSheet(item) : null,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.menu_book_rounded, size: 14, color: AppColors.primaryText),
                              SizedBox(width: 5),
                              Text(
                                'Ver técnica',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (ex?.cues != null && ex!.cues!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.cardLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.bolt_rounded, size: 16, color: AppColors.primaryText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ex.cues!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (item.coachNote != null && item.coachNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, size: 16, color: AppColors.primaryText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.coachNote!,
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Series ($doneInEx/${setsList.length})',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${item.prescription}${item.restSeconds > 0 ? ' · Descanso ${item.restSeconds}s' : ''}',
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.secondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Lista interactiva serie por serie
              ...List.generate(setsList.length, (setIdx) {
                final checked = setsList[setIdx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => _toggleSet(_currentIndex, setIdx),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: checked
                            ? AppColors.success.withValues(alpha: 0.14)
                            : AppColors.cardLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: checked
                              ? AppColors.success.withValues(alpha: 0.65)
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: checked ? AppColors.success : AppColors.surface,
                              border: Border.all(
                                color: checked ? AppColors.success : AppColors.borderStrong,
                              ),
                            ),
                            child: checked
                                ? const Icon(Icons.check, size: 16, color: Colors.black)
                                : Text(
                                    '${setIdx + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Semantics(
                              label:
                                  'Serie ${setIdx + 1}, ${_setActuals[_currentIndex]?[setIdx] ?? item.prescription}',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Serie ${setIdx + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: checked
                                          ? AppColors.success
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    _setActuals[_currentIndex]?[setIdx] ??
                                        item.prescription,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: _setActuals[_currentIndex]?[setIdx] !=
                                              null
                                          ? AppColors.primaryText
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                  if (_setActuals[_currentIndex]?[setIdx] == null)
                                    ...item.setLogs
                                        .where((l) => l.setNumber == setIdx + 1)
                                        .take(1)
                                        .map((prev) {
                                      final parts = <String>[
                                        if (prev.weightKg != null)
                                          '${prev.weightKg!.toStringAsFixed(prev.weightKg! % 1 == 0 ? 0 : 1)} kg',
                                        if (prev.repsCompleted != null)
                                          '${prev.repsCompleted} reps',
                                      ];
                                      if (parts.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      return Text(
                                        'Última marca: ${parts.join(' × ')}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Anotar peso o repeticiones',
                            onPressed: () => _editSetActual(_currentIndex, setIdx),
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            icon: Icon(
                              _setActuals[_currentIndex]?[setIdx] != null
                                  ? Icons.edit_rounded
                                  : Icons.edit_outlined,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              if (nextItem != null) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => _goToExercise(_currentIndex + 1),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.skip_next_rounded, color: AppColors.textMuted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'A CONTINUACIÓN',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                nextItem.exercise?.name ?? 'Siguiente bloque',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '${nextItem.sets}× ${nextItem.prescription}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.secondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Barra inferior fija: Anterior / CTA principal / Siguiente
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Ejercicio anterior',
                  onPressed: _currentIndex > 0
                      ? () => _goToExercise(_currentIndex - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _completeNextSetOrAdvance,
                    icon: Icon(
                      allInExDone
                          ? (isLastExercise
                              ? Icons.flag_rounded
                              : Icons.arrow_forward_rounded)
                          : Icons.check_circle_outline_rounded,
                    ),
                    label: Text(
                      allInExDone
                          ? (isLastExercise
                              ? 'Finalizar sesión'
                              : 'Siguiente ejercicio')
                          : 'Completar serie ${doneInEx + 1}/${setsList.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Siguiente ejercicio',
                  onPressed: !isLastExercise
                      ? () => _goToExercise(_currentIndex + 1)
                      : () {
                          _skipRest();
                          setState(() => _showSummary = true);
                        },
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryView(TextTheme textTheme) {
    final completedExercises =
        List.generate(_items.length, (i) => _isExerciseDone(i)).where((v) => v).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.cardHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.55)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.emoji_events_rounded, color: AppColors.success),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '¡Buen trabajo!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(widget.session.title, style: textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SummaryStat(
                      label: 'Duración',
                      value: _formatClock(_elapsedSeconds),
                    ),
                  ),
                  Expanded(
                    child: _SummaryStat(
                      label: 'Series',
                      value: '$_doneSetsCount/$_totalSetsCount',
                    ),
                  ),
                  Expanded(
                    child: _SummaryStat(
                      label: 'Ejercicios',
                      value: '$completedExercises/${_items.length}',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text('¿Cómo sentiste la sesión?', style: textTheme.titleMedium),
        const SizedBox(height: 12),

        Text('Esfuerzo percibido (RPE: $_rpe / 10)', style: textTheme.bodyMedium),
        Slider(
          value: _rpe.toDouble(),
          min: 1,
          max: 10,
          divisions: 9,
          activeColor: AppColors.primary,
          onChanged: (v) => setState(() => _rpe = v.round()),
        ),
        const SizedBox(height: 8),

        Text('Nivel de dolor articular ($_painLevel / 10)', style: textTheme.bodyMedium),
        Slider(
          value: _painLevel.toDouble(),
          min: 0,
          max: 10,
          divisions: 10,
          activeColor: _painLevel >= 4 ? AppColors.danger : AppColors.success,
          onChanged: (v) => setState(() => _painLevel = v.round()),
        ),
        const SizedBox(height: 12),

        Text('Para la próxima semana prefiero:', style: textTheme.bodyMedium),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'reduce', label: Text('Suave', maxLines: 1)),
            ButtonSegment(value: 'maintain', label: Text('Igual', maxLines: 1)),
            ButtonSegment(value: 'increase', label: Text('Más', maxLines: 1)),
          ],
          selected: {_nextIntensity},
          onSelectionChanged: (sel) => setState(() => _nextIntensity = sel.first),
        ),
        const SizedBox(height: 14),

        TextField(
          controller: _notesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Notas para tu Coach IA (opcional)',
            hintText: 'Ej. Sentí muy bien la movilidad, faltó aire al final...',
          ),
        ),

        if (_submitError != null) ...[
          const SizedBox(height: 12),
          Text(
            _submitError!,
            style: const TextStyle(color: AppColors.danger, fontSize: 13),
          ),
        ],

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _submitting ? null : _submitSession,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_rounded),
            label: Text(
              _submitting ? 'Guardando...' : 'Guardar y completar sesión',
            ),
          ),
        ),
        if (_items.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _submitting ? null : () => setState(() => _showSummary = false),
              child: const Text('Volver a los ejercicios'),
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _MediaPlaceholder extends StatelessWidget {
  const _MediaPlaceholder({required this.name, this.onRetry});

  final String name;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.fitness_center_rounded, size: 48, color: AppColors.primary),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Reintentar animación'),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuideBlock extends StatelessWidget {
  const _GuideBlock({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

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
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(body, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
