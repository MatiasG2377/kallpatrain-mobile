import '../../domain/models/coach.dart';
import '../../domain/models/onboarding_summary.dart';
import '../../domain/models/readiness.dart';
import '../../domain/models/training_plan.dart';
import 'api_client.dart';

/// Servicio HTTP stateless para catálogos, perfil, molestias, carreras, métricas y evolución.
class AthleteApiService {
  const AthleteApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<EquipmentItem>> fetchEquipmentCatalog() async {
    final res = await _apiClient.get<List<dynamic>>('/catalogs/equipment');
    return (res.data ?? const [])
        .map((e) => EquipmentItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<InjuryTag>> fetchInjuryCatalog() async {
    final res = await _apiClient.get<List<dynamic>>('/catalogs/injuries');
    return (res.data ?? const [])
        .map((e) => InjuryTag.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OnboardingSummary> fetchOnboardingSummary() async {
    final res = await _apiClient.get<Map<String, dynamic>>('/users/me/onboarding');
    return OnboardingSummary.fromJson(res.data!);
  }

  Future<UserProfile> updateProfile(UserProfilePatch patch) async {
    final res = await _apiClient.patch<Map<String, dynamic>>(
      '/users/me/profile',
      data: patch.toJson(),
    );
    return UserProfile.fromJson(res.data!);
  }

  Future<List<EquipmentItem>> replaceEquipment(List<int> equipmentIds) async {
    final res = await _apiClient.put<List<dynamic>>(
      '/users/me/equipment',
      data: {'equipment_ids': equipmentIds},
    );
    return (res.data ?? const [])
        .map((e) => EquipmentItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<UserLimitation> createLimitation({
    required int injuryTagId,
    required String severity,
    required int currentPainLevel,
    String? triggersNotes,
    bool isActive = true,
  }) async {
    final trimmed = triggersNotes?.trim();
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/limitations',
      data: {
        'injury_tag_id': injuryTagId,
        'severity': severity,
        'current_pain_level': isActive ? currentPainLevel : 0,
        'is_active': isActive,
        if (trimmed != null && trimmed.isNotEmpty) 'triggers_notes': trimmed,
      },
    );
    return UserLimitation.fromJson(res.data!);
  }

  Future<UserLimitation> updateLimitation(
    String limitationId, {
    String? severity,
    int? currentPainLevel,
    String? triggersNotes,
    bool? isActive,
  }) async {
    final res = await _apiClient.patch<Map<String, dynamic>>(
      '/users/me/limitations/$limitationId',
      data: {
        'severity': ?severity,
        'current_pain_level': ?currentPainLevel,
        'triggers_notes': ?triggersNotes,
        'is_active': ?isActive,
      },
    );
    return UserLimitation.fromJson(res.data!);
  }

  Future<void> deleteLimitation(String limitationId) async {
    await _apiClient.delete<void>('/users/me/limitations/$limitationId');
  }

  Future<List<RaceEvent>> fetchRaceEvents() async {
    final res = await _apiClient.get<List<dynamic>>('/users/me/races');
    return (res.data ?? const [])
        .map((e) => RaceEvent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RaceEvent> createRaceEvent({
    required String distance,
    required String priority,
    String? eventName,
    DateTime? eventDate,
    String? notes,
  }) async {
    final trimmedName = eventName?.trim();
    final trimmedNotes = notes?.trim();
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/races',
      data: {
        'distance': distance,
        'priority': priority,
        if (trimmedName != null && trimmedName.isNotEmpty)
          'event_name': trimmedName,
        if (eventDate != null) 'event_date': _formatDate(eventDate),
        if (trimmedNotes != null && trimmedNotes.isNotEmpty) 'notes': trimmedNotes,
      },
    );
    return RaceEvent.fromJson(res.data!);
  }

  Future<void> deleteRaceEvent(String raceId) async {
    await _apiClient.delete<void>('/users/me/races/$raceId');
  }

  Future<AthleteMetric> createMetric({
    required String metricType,
    required double value,
    required String unit,
    String source = 'manual',
    String? notes,
  }) async {
    final trimmed = notes?.trim();
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/metrics',
      data: {
        'metric_type': metricType,
        'value': value.toStringAsFixed(2),
        'unit': unit,
        'source': source,
        if (trimmed != null && trimmed.isNotEmpty) 'notes': trimmed,
      },
    );
    return AthleteMetric.fromJson(res.data!);
  }

  Future<void> deleteMetric(String metricId) async {
    await _apiClient.delete<void>('/users/me/metrics/$metricId');
  }

  Future<AthleteEvolutionSummary> fetchEvolution() async {
    final res = await _apiClient.get<Map<String, dynamic>>('/users/me/evolution');
    return AthleteEvolutionSummary.fromJson(res.data!);
  }

  Future<TrainingPlan> generatePlan({bool forceRegenerate = true}) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/plan/generate',
      data: {'force_regenerate': forceRegenerate},
    );
    return TrainingPlan.fromJson(res.data!);
  }

  Future<TrainingPlan> advanceNextWeek() async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/plan/next-week',
    );
    return TrainingPlan.fromJson(res.data!);
  }

  Future<TrainingPlan> fetchCurrentPlan() async {
    final res = await _apiClient.get<Map<String, dynamic>>('/users/me/plan/current');
    return TrainingPlan.fromJson(res.data!);
  }

  Future<TrainingSession> submitSessionFeedback(
    String sessionId, {
    required String status,
    int? rpe,
    int? painLevel,
    String? nextIntensity,
    String? notes,
    List<Map<String, dynamic>>? setLogs,
  }) async {
    final trimmedNotes = notes?.trim();
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/plan/sessions/$sessionId/feedback',
      data: {
        'status': status,
        'athlete_rpe': ?rpe,
        'athlete_pain_level': ?painLevel,
        'athlete_next_intensity': ?nextIntensity,
        if (trimmedNotes != null && trimmedNotes.isNotEmpty) 'athlete_notes': trimmedNotes,
        if (setLogs != null && setLogs.isNotEmpty) 'set_logs': setLogs,
      },
    );
    return TrainingSession.fromJson(res.data!);
  }

  Future<List<PlanExerciseRef>> fetchExercisesCatalog({
    String? muscleGroup,
    String? libraryCategory,
  }) async {
    final query = <String, dynamic>{
      if (muscleGroup != null && muscleGroup.isNotEmpty) 'muscle_group': muscleGroup,
      if (libraryCategory != null && libraryCategory.isNotEmpty)
        'library_category': libraryCategory,
    };
    final res = await _apiClient.get<List<dynamic>>(
      '/catalogs/exercises',
      queryParameters: query.isEmpty ? null : query,
    );
    return (res.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PlanExerciseRef.fromJson)
        .toList();
  }

  Future<List<PlanExerciseRef>> fetchItemAlternatives(String itemId) async {
    final res = await _apiClient.get<List<dynamic>>(
      '/users/me/plan/items/$itemId/alternatives',
    );
    return (res.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PlanExerciseRef.fromJson)
        .toList();
  }

  Future<TrainingSessionItem> substituteSessionItem(
    String itemId,
    String exerciseId,
  ) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/plan/items/$itemId/substitute',
      data: {'exercise_id': exerciseId},
    );
    return TrainingSessionItem.fromJson(res.data!);
  }

  Future<CoachChatReply> chatWithCoach(String message) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/coach/chat',
      data: {'message': message.trim()},
    );
    return CoachChatReply.fromJson(res.data!);
  }

  Future<WeeklyReview> fetchWeeklyReview() async {
    final res = await _apiClient.get<Map<String, dynamic>>(
      '/users/me/coach/weekly-review',
    );
    return WeeklyReview.fromJson(res.data!);
  }

  Future<BodyProgressSummary> fetchBodyProgress() async {
    final res = await _apiClient.get<Map<String, dynamic>>('/users/me/body-progress');
    return BodyProgressSummary.fromJson(res.data!);
  }

  Future<ReadinessToday> fetchTodayReadiness() async {
    final res = await _apiClient.get<Map<String, dynamic>>('/users/me/readiness/today');
    return ReadinessToday.fromJson(res.data!);
  }

  Future<CheckinResult> createCheckin({
    required int painNow,
    int? pain24h,
    int? injuryTagId,
    double? sleepHours,
    int? fatigue,
    String? note,
    String? sessionId,
  }) async {
    final trimmed = note?.trim();
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/checkins',
      data: {
        'pain_now': painNow,
        'pain_24h': ?pain24h,
        'injury_tag_id': ?injuryTagId,
        'sleep_hours': ?sleepHours,
        'fatigue': ?fatigue,
        'session_id': ?sessionId,
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      },
    );
    return CheckinResult.fromJson(res.data!);
  }

  Future<SessionReadinessResult> evaluateSessionReadiness(
    String sessionId, {
    int? painNow,
    int? pain24h,
    int? injuryTagId,
    double? sleepHours,
    int? fatigue,
    String? note,
  }) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/users/me/plan/sessions/$sessionId/readiness',
      data: {
        'pain_now': ?painNow,
        'pain_24h': ?pain24h,
        'injury_tag_id': ?injuryTagId,
        'sleep_hours': ?sleepHours,
        'fatigue': ?fatigue,
        'note': ?note,
      },
    );
    return SessionReadinessResult.fromJson(res.data!);
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
