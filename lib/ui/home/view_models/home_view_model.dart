import 'package:flutter/foundation.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/onboarding_summary.dart';
import '../../../domain/models/readiness.dart';
import '../../../domain/models/training_plan.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

typedef NewEvolutionEntry = ({
  String metricType,
  double value,
  String unit,
  String? notes,
});

typedef DailyCheckinInput = ({
  int painNow,
  int? pain24h,
  int? injuryTagId,
  double? sleepHours,
  int? fatigue,
  String? note,
});

typedef LimitationEvolutionUpdate = ({
  String id,
  int painLevel,
  bool isActive,
});

/// ViewModel de la pantalla principal con resumen híbrido y evolución histórica.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this.athleteRepository,
    required this.authRepository,
  }) {
    loadEvolution = Command0(_loadEvolution)..execute();
    logEntry = Command1(_logEntry);
    updateLimitation = Command1(_updateLimitation);
    submitCheckin = Command1(_submitCheckin);
  }

  final AthleteRepository athleteRepository;
  final AuthRepository authRepository;

  late final Command0<void> loadEvolution;
  late final Command1<void, NewEvolutionEntry> logEntry;
  late final Command1<void, LimitationEvolutionUpdate> updateLimitation;
  late final Command1<void, DailyCheckinInput> submitCheckin;

  AthleteEvolutionSummary? _evolution;
  AthleteEvolutionSummary? get evolution => _evolution;

  TrainingPlan? _currentPlan;
  TrainingPlan? get currentPlan => _currentPlan;

  BodyProgressSummary? _bodyProgress;
  BodyProgressSummary? get bodyProgress => _bodyProgress;

  ReadinessToday? _readiness;
  ReadinessToday? get readiness => _readiness;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<Result<void>> _loadEvolution() async {
    _errorMessage = null;
    final res = await athleteRepository.loadEvolution();
    switch (res) {
      case Ok(:final value):
        _evolution = value;
        final planRes = await athleteRepository.getCurrentPlan();
        if (planRes is Ok<TrainingPlan>) {
          _currentPlan = planRes.value;
        } else {
          _currentPlan = null;
        }
        final bodyRes = await athleteRepository.getBodyProgress();
        if (bodyRes is Ok<BodyProgressSummary>) {
          _bodyProgress = bodyRes.value;
        }
        final readinessRes = await athleteRepository.getTodayReadiness();
        if (readinessRes is Ok<ReadinessToday>) {
          _readiness = readinessRes.value;
        } else {
          _readiness = null;
        }
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = error is ApiException
            ? error.message
            : 'No pudimos cargar tu evolución.';
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _logEntry(NewEvolutionEntry entry) async {
    _errorMessage = null;

    if (entry.metricType == 'weight_kg') {
      final profileRes = await athleteRepository.updateProfile(
        UserProfilePatch(weightKg: entry.value),
      );
      if (profileRes is Error<UserProfile>) {
        _errorMessage = _extractMessage(profileRes.error);
        notifyListeners();
        return Result.error(profileRes.error);
      }
    } else {
      final metricRes = await athleteRepository.createMetric(
        metricType: entry.metricType,
        value: entry.value,
        unit: entry.unit,
        source: 'manual',
        notes: entry.notes,
      );
      if (metricRes is Error<AthleteMetric>) {
        _errorMessage = _extractMessage(metricRes.error);
        notifyListeners();
        return Result.error(metricRes.error);
      }
    }

    return _loadEvolution();
  }

  Future<Result<void>> _updateLimitation(LimitationEvolutionUpdate input) async {
    _errorMessage = null;
    final res = await athleteRepository.updateLimitation(
      input.id,
      currentPainLevel: input.painLevel,
      isActive: input.isActive,
    );
    if (res is Error<UserLimitation>) {
      _errorMessage = _extractMessage(res.error);
      notifyListeners();
      return Result.error(res.error);
    }
    return _loadEvolution();
  }

  Future<Result<void>> _submitCheckin(DailyCheckinInput input) async {
    _errorMessage = null;
    final res = await athleteRepository.createCheckin(
      painNow: input.painNow,
      pain24h: input.pain24h,
      injuryTagId: input.injuryTagId,
      sleepHours: input.sleepHours,
      fatigue: input.fatigue,
      note: input.note,
    );
    if (res is Error<CheckinResult>) {
      _errorMessage = _extractMessage(res.error);
      notifyListeners();
      return Result.error(res.error);
    }
    return _loadEvolution();
  }

  String _extractMessage(Exception error) {
    return error is ApiException
        ? error.message
        : 'No se pudo guardar la actualización.';
  }

  @override
  void dispose() {
    loadEvolution.dispose();
    logEntry.dispose();
    updateLimitation.dispose();
    submitCheckin.dispose();
    super.dispose();
  }
}
