import '../../domain/models/coach.dart';
import '../../domain/models/onboarding_summary.dart';
import '../../domain/models/readiness.dart';
import '../../domain/models/training_plan.dart';
import '../../utils/result.dart';
import '../services/athlete_api_service.dart';
import 'athlete_repository.dart';

/// Implementación HTTP de [AthleteRepository] sobre `kallpatrain-api`.
class AthleteRepositoryRemote implements AthleteRepository {
  AthleteRepositoryRemote({required this.apiService});

  final AthleteApiService apiService;

  List<EquipmentItem>? _cachedEquipment;
  List<InjuryTag>? _cachedInjuries;

  @override
  Future<
      Result<
          ({
            OnboardingSummary summary,
            List<EquipmentItem> equipmentCatalog,
            List<InjuryTag> injuryCatalog,
          })>> loadOnboardingWorkspace() async {
    try {
      final summaryFuture = apiService.fetchOnboardingSummary();
      final equipmentFuture = _cachedEquipment != null
          ? Future.value(_cachedEquipment!)
          : apiService.fetchEquipmentCatalog();
      final injuriesFuture = _cachedInjuries != null
          ? Future.value(_cachedInjuries!)
          : apiService.fetchInjuryCatalog();

      final results = await Future.wait([
        summaryFuture,
        equipmentFuture,
        injuriesFuture,
      ]);

      final summary = results[0] as OnboardingSummary;
      final eqCatalog = results[1] as List<EquipmentItem>;
      final injCatalog = results[2] as List<InjuryTag>;
      _cachedEquipment = eqCatalog;
      _cachedInjuries = injCatalog;

      return Result.ok((
        summary: summary,
        equipmentCatalog: eqCatalog,
        injuryCatalog: injCatalog,
      ));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<UserProfile>> updateProfile(UserProfilePatch patch) async {
    try {
      return Result.ok(await apiService.updateProfile(patch));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<List<EquipmentItem>>> replaceEquipment(List<int> equipmentIds) async {
    try {
      return Result.ok(await apiService.replaceEquipment(equipmentIds));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<UserLimitation>> createLimitation({
    required int injuryTagId,
    required String severity,
    required int currentPainLevel,
    String? triggersNotes,
    bool isActive = true,
  }) async {
    try {
      return Result.ok(
        await apiService.createLimitation(
          injuryTagId: injuryTagId,
          severity: severity,
          currentPainLevel: currentPainLevel,
          triggersNotes: triggersNotes,
          isActive: isActive,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<UserLimitation>> updateLimitation(
    String limitationId, {
    String? severity,
    int? currentPainLevel,
    String? triggersNotes,
    bool? isActive,
  }) async {
    try {
      return Result.ok(
        await apiService.updateLimitation(
          limitationId,
          severity: severity,
          currentPainLevel: currentPainLevel,
          triggersNotes: triggersNotes,
          isActive: isActive,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<void>> deleteLimitation(String limitationId) async {
    try {
      await apiService.deleteLimitation(limitationId);
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<List<RaceEvent>>> loadRaceEvents() async {
    try {
      return Result.ok(await apiService.fetchRaceEvents());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<RaceEvent>> createRaceEvent({
    required String distance,
    required String priority,
    String? eventName,
    DateTime? eventDate,
    String? notes,
  }) async {
    try {
      return Result.ok(
        await apiService.createRaceEvent(
          distance: distance,
          priority: priority,
          eventName: eventName,
          eventDate: eventDate,
          notes: notes,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<void>> deleteRaceEvent(String raceId) async {
    try {
      await apiService.deleteRaceEvent(raceId);
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<AthleteMetric>> createMetric({
    required String metricType,
    required double value,
    required String unit,
    String source = 'manual',
    String? notes,
  }) async {
    try {
      return Result.ok(
        await apiService.createMetric(
          metricType: metricType,
          value: value,
          unit: unit,
          source: source,
          notes: notes,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<void>> deleteMetric(String metricId) async {
    try {
      await apiService.deleteMetric(metricId);
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<AthleteEvolutionSummary>> loadEvolution() async {
    try {
      return Result.ok(await apiService.fetchEvolution());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<TrainingPlan>> generatePlan({bool forceRegenerate = true}) async {
    try {
      return Result.ok(await apiService.generatePlan(forceRegenerate: forceRegenerate));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<TrainingPlan>> getCurrentPlan() async {
    try {
      return Result.ok(await apiService.fetchCurrentPlan());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<TrainingPlan>> advanceNextWeek() async {
    try {
      return Result.ok(await apiService.advanceNextWeek());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<TrainingSession>> submitSessionFeedback(
    String sessionId, {
    required String status,
    int? rpe,
    int? painLevel,
    String? nextIntensity,
    String? notes,
    List<Map<String, dynamic>>? setLogs,
  }) async {
    try {
      return Result.ok(
        await apiService.submitSessionFeedback(
          sessionId,
          status: status,
          rpe: rpe,
          painLevel: painLevel,
          nextIntensity: nextIntensity,
          notes: notes,
          setLogs: setLogs,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<List<PlanExerciseRef>>> listExercises({
    String? muscleGroup,
    String? libraryCategory,
  }) async {
    try {
      return Result.ok(
        await apiService.fetchExercisesCatalog(
          muscleGroup: muscleGroup,
          libraryCategory: libraryCategory,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<List<PlanExerciseRef>>> listItemAlternatives(String itemId) async {
    try {
      return Result.ok(await apiService.fetchItemAlternatives(itemId));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<TrainingSessionItem>> substituteSessionItem(
    String itemId,
    String exerciseId,
  ) async {
    try {
      return Result.ok(await apiService.substituteSessionItem(itemId, exerciseId));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<CoachChatReply>> chatWithCoach(String message) async {
    try {
      return Result.ok(await apiService.chatWithCoach(message));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<WeeklyReview>> getWeeklyReview() async {
    try {
      return Result.ok(await apiService.fetchWeeklyReview());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<BodyProgressSummary>> getBodyProgress() async {
    try {
      return Result.ok(await apiService.fetchBodyProgress());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<ReadinessToday>> getTodayReadiness() async {
    try {
      return Result.ok(await apiService.fetchTodayReadiness());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<CheckinResult>> createCheckin({
    required int painNow,
    int? pain24h,
    int? injuryTagId,
    double? sleepHours,
    int? fatigue,
    String? note,
    String? sessionId,
  }) async {
    try {
      return Result.ok(
        await apiService.createCheckin(
          painNow: painNow,
          pain24h: pain24h,
          injuryTagId: injuryTagId,
          sleepHours: sleepHours,
          fatigue: fatigue,
          note: note,
          sessionId: sessionId,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  Future<Result<SessionReadinessResult>> evaluateSessionReadiness(
    String sessionId, {
    int? painNow,
    int? pain24h,
    int? injuryTagId,
    double? sleepHours,
    int? fatigue,
    String? note,
  }) async {
    try {
      return Result.ok(
        await apiService.evaluateSessionReadiness(
          sessionId,
          painNow: painNow,
          pain24h: pain24h,
          injuryTagId: injuryTagId,
          sleepHours: sleepHours,
          fatigue: fatigue,
          note: note,
        ),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
