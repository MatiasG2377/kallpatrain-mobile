import '../../domain/models/coach.dart';
import '../../domain/models/onboarding_summary.dart';
import '../../domain/models/readiness.dart';
import '../../domain/models/training_plan.dart';
import '../../utils/result.dart';

/// Fuente de verdad del perfil híbrido, catálogos, molestias, temporada y evolución.
abstract interface class AthleteRepository {
  Future<
      Result<
          ({
            OnboardingSummary summary,
            List<EquipmentItem> equipmentCatalog,
            List<InjuryTag> injuryCatalog,
          })>> loadOnboardingWorkspace();

  Future<Result<UserProfile>> updateProfile(UserProfilePatch patch);

  Future<Result<List<EquipmentItem>>> replaceEquipment(List<int> equipmentIds);

  Future<Result<UserLimitation>> createLimitation({
    required int injuryTagId,
    required String severity,
    required int currentPainLevel,
    String? triggersNotes,
    bool isActive,
  });

  Future<Result<UserLimitation>> updateLimitation(
    String limitationId, {
    String? severity,
    int? currentPainLevel,
    String? triggersNotes,
    bool? isActive,
  });

  Future<Result<void>> deleteLimitation(String limitationId);

  Future<Result<List<RaceEvent>>> loadRaceEvents();

  Future<Result<RaceEvent>> createRaceEvent({
    required String distance,
    required String priority,
    String? eventName,
    DateTime? eventDate,
    String? notes,
  });

  Future<Result<void>> deleteRaceEvent(String raceId);

  Future<Result<AthleteMetric>> createMetric({
    required String metricType,
    required double value,
    required String unit,
    String source,
    String? notes,
  });

  Future<Result<void>> deleteMetric(String metricId);

  Future<Result<AthleteEvolutionSummary>> loadEvolution();

  Future<Result<TrainingPlan>> generatePlan({bool forceRegenerate = true});

  Future<Result<TrainingPlan>> advanceNextWeek();

  Future<Result<TrainingPlan>> getCurrentPlan();

  Future<Result<TrainingSession>> submitSessionFeedback(
    String sessionId, {
    required String status,
    int? rpe,
    int? painLevel,
    String? nextIntensity,
    String? notes,
    List<Map<String, dynamic>>? setLogs,
  });

  Future<Result<List<PlanExerciseRef>>> listExercises({
    String? muscleGroup,
    String? libraryCategory,
  });

  Future<Result<List<PlanExerciseRef>>> listItemAlternatives(String itemId);

  Future<Result<TrainingSessionItem>> substituteSessionItem(
    String itemId,
    String exerciseId,
  );

  Future<Result<CoachChatReply>> chatWithCoach(String message);

  Future<Result<WeeklyReview>> getWeeklyReview();

  Future<Result<BodyProgressSummary>> getBodyProgress();

  Future<Result<ReadinessToday>> getTodayReadiness();

  Future<Result<CheckinResult>> createCheckin({
    required int painNow,
    int? pain24h,
    int? injuryTagId,
    double? sleepHours,
    int? fatigue,
    String? note,
    String? sessionId,
  });

  Future<Result<SessionReadinessResult>> evaluateSessionReadiness(
    String sessionId, {
    int? painNow,
    int? pain24h,
    int? injuryTagId,
    double? sleepHours,
    int? fatigue,
    String? note,
  });
}
