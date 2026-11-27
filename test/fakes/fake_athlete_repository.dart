import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/data/services/api_client.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/utils/result.dart';

import 'fake_auth_repository.dart';

/// Fake en memoria de [AthleteRepository] para probar onboarding v2, temporada y evolución.
class FakeAthleteRepository implements AthleteRepository {
  FakeAthleteRepository({
    this.authRepository,
    UserProfile? initialProfile,
    List<AthleteMetric>? initialMetrics,
    List<UserLimitation>? initialLimitations,
    List<RaceEvent>? initialRaces,
  })  : _profile = initialProfile ??
            const UserProfile(
              id: 'prof-1',
              userId: '11111111-1111-1111-1111-111111111111',
              onboardingStep: 0,
              onboardingCompleted: false,
            ),
        _metrics = List<AthleteMetric>.of(initialMetrics ?? const []),
        _limitations = List<UserLimitation>.of(initialLimitations ?? const []),
        _raceEvents = List<RaceEvent>.of(initialRaces ?? const []);

  final FakeAuthRepository? authRepository;
  UserProfile _profile;
  List<EquipmentItem> _equipment = const [];
  final List<UserLimitation> _limitations;
  final List<AthleteMetric> _metrics;
  final List<RaceEvent> _raceEvents;

  static const List<EquipmentItem> defaultEquipmentCatalog = [
    EquipmentItem(
      id: 1,
      slug: 'bodyweight',
      name: 'Peso corporal (sin equipo)',
      category: 'strength',
    ),
    EquipmentItem(
      id: 2,
      slug: 'dumbbells',
      name: 'Mancuernas',
      category: 'strength',
    ),
    EquipmentItem(
      id: 3,
      slug: 'resistance_bands',
      name: 'Bandas de resistencia',
      category: 'rehab',
    ),
  ];

  static const List<InjuryTag> defaultInjuryCatalog = [
    InjuryTag(
      id: 1,
      slug: 'knee_lateral',
      name: 'Dolor lateral de rodilla',
      bodyRegion: 'knee',
    ),
    InjuryTag(
      id: 2,
      slug: 'lower_back',
      name: 'Molestia lumbar',
      bodyRegion: 'back',
    ),
  ];

  @override
  Future<
      Result<
          ({
            OnboardingSummary summary,
            List<EquipmentItem> equipmentCatalog,
            List<InjuryTag> injuryCatalog,
          })>> loadOnboardingWorkspace() async {
    return Result.ok((
      summary: OnboardingSummary(
        profile: _profile,
        equipment: _equipment,
        limitations: List<UserLimitation>.unmodifiable(_limitations),
        metrics: List<AthleteMetric>.unmodifiable(_metrics),
        raceEvents: List<RaceEvent>.unmodifiable(_raceEvents),
      ),
      equipmentCatalog: defaultEquipmentCatalog,
      injuryCatalog: defaultInjuryCatalog,
    ));
  }

  @override
  Future<Result<UserProfile>> updateProfile(UserProfilePatch patch) async {
    final now = DateTime.now();
    final termsAccepted = patch.acceptTerms == true
        ? (_profile.termsAcceptedAt ?? now)
        : _profile.termsAcceptedAt;
    final aiConsent = patch.acceptAiData == true
        ? (_profile.aiDataConsentAt ?? now)
        : _profile.aiDataConsentAt;

    if (patch.onboardingCompleted == true &&
        (termsAccepted == null || aiConsent == null)) {
      return const Result.error(
        ApiException('Falta aceptar términos y permiso de personalización.', statusCode: 422),
      );
    }

    final chest = patch.parqChestPain ?? _profile.parqChestPain;
    final dizziness = patch.parqDizziness ?? _profile.parqDizziness;
    final heart = patch.parqHeartCondition ?? _profile.parqHeartCondition;
    final bone = patch.parqBoneJointIssue ?? _profile.parqBoneJointIssue;
    final advice = patch.parqMedicalAdvice ?? _profile.parqMedicalAdvice;
    final clearance = [chest, dizziness, heart, bone, advice].any((e) => e == true);

    final nextStrengthDays = patch.strengthWeekdays ?? _profile.strengthWeekdays;
    final nextRunDays = patch.runningWeekdays ?? _profile.runningWeekdays;

    _profile = UserProfile(
      id: _profile.id,
      userId: _profile.userId,
      onboardingStep: patch.onboardingStep ?? _profile.onboardingStep,
      onboardingCompleted:
          patch.onboardingCompleted ?? _profile.onboardingCompleted,
      birthDate: patch.birthDate ?? _profile.birthDate,
      biologicalSex: patch.biologicalSex ?? _profile.biologicalSex,
      heightCm: patch.heightCm ?? _profile.heightCm,
      weightKg: patch.weightKg ?? _profile.weightKg,
      primaryGoal: patch.primaryGoal ?? _profile.primaryGoal,
      trainingWhy: patch.trainingWhy ?? _profile.trainingWhy,
      coachingTone: patch.coachingTone ?? _profile.coachingTone,
      targetRaceDistance: _profile.targetRaceDistance,
      targetRaceDate: _profile.targetRaceDate,
      yearsTraining: patch.yearsTraining ?? _profile.yearsTraining,
      strengthExperience: patch.strengthExperience ?? _profile.strengthExperience,
      runningExperience: patch.runningExperience ?? _profile.runningExperience,
      strengthDaysPerWeek: patch.strengthWeekdays != null
          ? nextStrengthDays.length
          : (patch.strengthDaysPerWeek ?? _profile.strengthDaysPerWeek),
      runningDaysPerWeek: patch.runningWeekdays != null
          ? nextRunDays.length
          : (patch.runningDaysPerWeek ?? _profile.runningDaysPerWeek),
      strengthWeekdays: nextStrengthDays,
      runningWeekdays: nextRunDays,
      sessionDurationMinutes:
          patch.sessionDurationMinutes ?? _profile.sessionDurationMinutes,
      preferredTrainingWindow:
          patch.preferredTrainingWindow ?? _profile.preferredTrainingWindow,
      timezone: patch.timezone ?? _profile.timezone,
      trainingLocation: patch.trainingLocation ?? _profile.trainingLocation,
      avgSleepHours: patch.avgSleepHours ?? _profile.avgSleepHours,
      sleepQuality: patch.sleepQuality ?? _profile.sleepQuality,
      occupationActivityLevel:
          patch.occupationActivityLevel ?? _profile.occupationActivityLevel,
      nutritionFocus: patch.nutritionFocus ?? _profile.nutritionFocus,
      dietaryRestrictions: patch.dietaryRestrictions ?? _profile.dietaryRestrictions,
      cityAltitudeMeters: patch.cityAltitudeMeters ?? _profile.cityAltitudeMeters,
      preferredUnits: patch.preferredUnits ?? _profile.preferredUnits,
      notesForAi: patch.notesForAi ?? _profile.notesForAi,
      parqChestPain: chest,
      parqDizziness: dizziness,
      parqHeartCondition: heart,
      parqBoneJointIssue: bone,
      parqMedicalAdvice: advice,
      medicalClearanceRequired: clearance,
      parqCompletedAt: now,
      termsAcceptedAt: termsAccepted,
      aiDataConsentAt: aiConsent,
      menstrualTrackingEnabled:
          patch.menstrualTrackingEnabled ?? _profile.menstrualTrackingEnabled,
      menstrualCycleLengthDays:
          patch.menstrualCycleLengthDays ?? _profile.menstrualCycleLengthDays,
      menstrualCycleNotes: patch.menstrualCycleNotes ?? _profile.menstrualCycleNotes,
    );

    if (patch.weightKg != null) {
      _metrics.add(
        AthleteMetric(
          id: 'm-${_metrics.length + 1}',
          metricType: 'weight_kg',
          value: patch.weightKg!,
          unit: 'kg',
          source: _profile.onboardingCompleted ? 'manual' : 'onboarding',
          recordedAt: now,
        ),
      );
    }

    if (_profile.onboardingCompleted) {
      authRepository?.markOnboardingCompleted();
    }

    return Result.ok(_profile);
  }

  @override
  Future<Result<List<EquipmentItem>>> replaceEquipment(List<int> equipmentIds) async {
    _equipment = defaultEquipmentCatalog
        .where((item) => equipmentIds.contains(item.id))
        .toList();
    return Result.ok(_equipment);
  }

  @override
  Future<Result<UserLimitation>> createLimitation({
    required int injuryTagId,
    required String severity,
    required int currentPainLevel,
    String? triggersNotes,
    bool isActive = true,
  }) async {
    final tag = defaultInjuryCatalog.firstWhere((e) => e.id == injuryTagId);
    final created = UserLimitation(
      id: 'lim-${_limitations.length + 1}',
      injuryTagId: injuryTagId,
      injuryTag: tag,
      severity: severity,
      currentPainLevel: isActive ? currentPainLevel : 0,
      triggersNotes: triggersNotes?.trim().isEmpty == true ? null : triggersNotes,
      isActive: isActive,
      reportedAt: DateTime.now(),
      resolvedAt: isActive ? null : DateTime.now(),
    );
    _limitations.insert(0, created);
    return Result.ok(created);
  }

  @override
  Future<Result<UserLimitation>> updateLimitation(
    String limitationId, {
    String? severity,
    int? currentPainLevel,
    String? triggersNotes,
    bool? isActive,
  }) async {
    final idx = _limitations.indexWhere((l) => l.id == limitationId);
    final old = _limitations[idx];
    final nextActive = isActive ?? old.isActive;
    final updated = UserLimitation(
      id: old.id,
      injuryTagId: old.injuryTagId,
      injuryTag: old.injuryTag,
      severity: severity ?? old.severity,
      currentPainLevel: currentPainLevel ?? old.currentPainLevel,
      triggersNotes: triggersNotes ?? old.triggersNotes,
      isActive: nextActive,
      reportedAt: old.reportedAt,
      resolvedAt: nextActive ? null : DateTime.now(),
    );
    _limitations[idx] = updated;
    return Result.ok(updated);
  }

  @override
  Future<Result<void>> deleteLimitation(String limitationId) async {
    _limitations.removeWhere((l) => l.id == limitationId);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<RaceEvent>>> loadRaceEvents() async {
    return Result.ok(List<RaceEvent>.unmodifiable(_raceEvents));
  }

  @override
  Future<Result<RaceEvent>> createRaceEvent({
    required String distance,
    required String priority,
    String? eventName,
    DateTime? eventDate,
    String? notes,
  }) async {
    if (priority == 'A') {
      for (var i = 0; i < _raceEvents.length; i++) {
        if (_raceEvents[i].priority == 'A') {
          final prev = _raceEvents[i];
          _raceEvents[i] = RaceEvent(
            id: prev.id,
            distance: prev.distance,
            priority: 'B',
            eventName: prev.eventName,
            eventDate: prev.eventDate,
            notes: prev.notes,
          );
        }
      }
    }
    final created = RaceEvent(
      id: 'race-${_raceEvents.length + 1}',
      distance: distance,
      priority: priority,
      eventName: eventName?.trim().isEmpty == true ? null : eventName?.trim(),
      eventDate: eventDate,
      notes: notes,
    );
    _raceEvents.add(created);
    return Result.ok(created);
  }

  @override
  Future<Result<void>> deleteRaceEvent(String raceId) async {
    _raceEvents.removeWhere((e) => e.id == raceId);
    return const Result.ok(null);
  }

  @override
  Future<Result<AthleteMetric>> createMetric({
    required String metricType,
    required double value,
    required String unit,
    String source = 'manual',
    String? notes,
  }) async {
    final created = AthleteMetric(
      id: 'm-${_metrics.length + 1}',
      metricType: metricType,
      value: value,
      unit: unit,
      source: source,
      notes: notes,
      recordedAt: DateTime.now(),
    );
    _metrics.add(created);
    return Result.ok(created);
  }

  @override
  Future<Result<void>> deleteMetric(String metricId) async {
    _metrics.removeWhere((m) => m.id == metricId);
    return const Result.ok(null);
  }

  @override
  Future<Result<AthleteEvolutionSummary>> loadEvolution() async {
    final grouped = <String, List<AthleteMetric>>{};
    for (final m in _metrics) {
      grouped.putIfAbsent(m.metricType, () => []).add(m);
    }

    final series = grouped.entries.map((entry) {
      final first = entry.value.first;
      final latest = entry.value.last;
      return MetricEvolutionSeries(
        metricType: entry.key,
        unit: latest.unit,
        baselineValue: first.value,
        latestValue: latest.value,
        delta: latest.value - first.value,
        count: entry.value.length,
        points: List<AthleteMetric>.unmodifiable(entry.value),
      );
    }).toList();

    return Result.ok(
      AthleteEvolutionSummary(
        profile: _profile,
        weeklyTotalSessions:
            (_profile.strengthDaysPerWeek ?? 0) + (_profile.runningDaysPerWeek ?? 0),
        metricSeries: series,
        limitations: List<UserLimitation>.unmodifiable(_limitations),
        raceEvents: List<RaceEvent>.unmodifiable(_raceEvents),
      ),
    );
  }
}
