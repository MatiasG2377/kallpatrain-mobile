import 'package:flutter/foundation.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/training_plan.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

typedef SessionFeedbackInput = ({
  String sessionId,
  String status,
  int? rpe,
  int? painLevel,
  String? nextIntensity,
  String? notes,
  List<Map<String, dynamic>>? setLogs,
});

/// ViewModel de la pantalla "Mi Plan" con generación bajo demanda y check-in diario.
class PlanViewModel extends ChangeNotifier {
  PlanViewModel({required this.athleteRepository}) {
    loadPlan = Command0(_loadPlan)..execute();
    generatePlan = Command0(_generatePlan);
    advanceNextWeek = Command0(_advanceNextWeek);
    submitFeedback = Command1(_submitFeedback);
  }

  final AthleteRepository athleteRepository;

  late final Command0<void> loadPlan;
  late final Command0<void> generatePlan;
  late final Command0<void> advanceNextWeek;
  late final Command1<void, SessionFeedbackInput> submitFeedback;

  TrainingPlan? _plan;
  TrainingPlan? get plan => _plan;

  String _selectedWeekday = 'mon';
  String get selectedWeekday => _selectedWeekday;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void selectWeekday(String weekday) {
    if (_selectedWeekday == weekday) return;
    _selectedWeekday = weekday;
    notifyListeners();
  }

  TrainingSession? get selectedSession {
    final sessions = _plan?.sessions;
    if (sessions == null || sessions.isEmpty) return null;
    for (final s in sessions) {
      if (s.weekday == _selectedWeekday) return s;
    }
    return null;
  }

  void _syncSelectedDayWithPlan(TrainingPlan plan) {
    if (plan.sessions.isEmpty) return;
    final hasCurrent = plan.sessions.any((s) => s.weekday == _selectedWeekday);
    if (!hasCurrent) {
      _selectedWeekday = plan.sessions.first.weekday;
    }
  }

  Future<Result<void>> _loadPlan() async {
    _errorMessage = null;
    final res = await athleteRepository.getCurrentPlan();
    switch (res) {
      case Ok(:final value):
        _plan = value;
        _syncSelectedDayWithPlan(value);
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        if (error is ApiException && error.statusCode == 404) {
          _plan = null;
          notifyListeners();
          return const Result.ok(null);
        }
        _errorMessage = error is ApiException
            ? error.message
            : 'No pudimos cargar tu plan de entrenamiento.';
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _generatePlan() async {
    _errorMessage = null;
    final res = await athleteRepository.generatePlan(forceRegenerate: true);
    switch (res) {
      case Ok(:final value):
        _plan = value;
        _syncSelectedDayWithPlan(value);
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = error is ApiException
            ? error.message
            : 'No pudimos generar tu plan en este momento.';
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _advanceNextWeek() async {
    _errorMessage = null;
    final res = await athleteRepository.advanceNextWeek();
    switch (res) {
      case Ok(:final value):
        _plan = value;
        _syncSelectedDayWithPlan(value);
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = error is ApiException
            ? error.message
            : 'No pudimos avanzar a la siguiente semana.';
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _submitFeedback(SessionFeedbackInput input) async {
    _errorMessage = null;
    final res = await athleteRepository.submitSessionFeedback(
      input.sessionId,
      status: input.status,
      rpe: input.rpe,
      painLevel: input.painLevel,
      nextIntensity: input.nextIntensity,
      notes: input.notes,
      setLogs: input.setLogs,
    );
    switch (res) {
      case Ok(:final value):
        final current = _plan;
        if (current != null) {
          final updatedSessions = current.sessions
              .map((s) => s.id == value.id ? value : s)
              .toList();
          _plan = TrainingPlan(
            id: current.id,
            userId: current.userId,
            version: current.version,
            status: current.status,
            title: current.title,
            coachSummary: current.coachSummary,
            safetyBanner: current.safetyBanner,
            macroPhases: current.macroPhases,
            weeklyFocus: current.weeklyFocus,
            sourceAgentKey: current.sourceAgentKey,
            sourceAgentVersion: current.sourceAgentVersion,
            generationMode: current.generationMode,
            isCurrent: current.isCurrent,
            createdAt: current.createdAt,
            sessions: updatedSessions,
          );
        }
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = error is ApiException
            ? error.message
            : 'No pudimos guardar el check-in de tu sesión.';
        notifyListeners();
        return Result.error(error);
    }
  }

  @override
  void dispose() {
    loadPlan.dispose();
    generatePlan.dispose();
    advanceNextWeek.dispose();
    submitFeedback.dispose();
    super.dispose();
  }
}
