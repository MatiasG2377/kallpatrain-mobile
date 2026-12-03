import 'package:kallpa_train/data/repositories/athlete_repository.dart';
import 'package:kallpa_train/data/services/api_client.dart';
import 'package:kallpa_train/domain/models/coach.dart';
import 'package:kallpa_train/domain/models/onboarding_summary.dart';
import 'package:kallpa_train/domain/models/readiness.dart';
import 'package:kallpa_train/domain/models/training_plan.dart';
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
  TrainingPlan? _currentPlan;
  AthleteCheckin? _lastCheckin;
  ReadinessDecisionInfo? _lastDecision;
  final Map<String, double> _zoneScores = {
    'chest': 0.0,
    'shoulders': 0.0,
    'arms': 0.0,
    'back': 0.0,
    'core': 0.0,
    'glutes': 0.0,
    'legs': 0.0,
    'cardio': 0.0,
  };
  final Map<String, int> _zoneSessions = {};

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
      intensityPreference: patch.intensityPreference ?? _profile.intensityPreference,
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
      weekdayFocusMap: patch.weekdayFocusMap ?? _profile.weekdayFocusMap,
      weeklyCustomConfig: patch.weeklyCustomConfig ?? _profile.weeklyCustomConfig,
      sessionDurationMinutes: patch.clearSessionDuration
          ? null
          : (patch.sessionDurationMinutes ?? _profile.sessionDurationMinutes),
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

  @override
  Future<Result<TrainingPlan>> generatePlan({bool forceRegenerate = true}) async {
    if (!forceRegenerate && _currentPlan != null) {
      return Result.ok(_currentPlan!);
    }
    final nextVersion = (_currentPlan?.version ?? 0) + 1;
    final hasParq = _profile.medicalClearanceRequired;
    final created = TrainingPlan(
      id: 'plan-$nextVersion',
      userId: _profile.userId,
      version: nextVersion,
      status: hasParq ? 'needs_clearance' : 'active',
      title: 'Plan Inicial · Rendimiento Híbrido',
      coachSummary:
          'Plan de arranque calibrado para tus sesiones L–D, respetando molestias y equipo.',
      safetyBanner: hasParq
          ? 'Aviso PAR-Q activo: mantén esfuerzo RPE <= 6/10 hasta validación médica.'
          : null,
      macroPhases: const [
        MacroPhase(
          phaseNumber: 1,
          name: 'Base Técnica',
          weeks: 'Semanas 1-3',
          focus: 'Control motor y estabilidad de cadera',
        ),
      ],
      weeklyFocus: 'Técnica limpia y registro de RPE post-sesión.',
      sourceAgentKey: 'onboarding_plan_architect',
      sourceAgentVersion: 1,
      generationMode: 'fallback',
      isCurrent: true,
      createdAt: DateTime.now(),
      sessions: [
        TrainingSession(
          id: 'sess-mon-$nextVersion',
          planId: 'plan-$nextVersion',
          weekNumber: 1,
          weekday: 'mon',
          dayOrder: 0,
          sessionType: 'strength',
          title: 'Lunes · Fuerza y Estabilidad',
          objective: 'Activar glúteo medio y patrón base sin fatiga excesiva.',
          estimatedMinutes: 45,
          targetRpe: hasParq ? 6 : 7,
          status: 'planned',
          items: const [
            TrainingSessionItem(
              id: 'item-1',
              exerciseId: 'ex-clam-1',
              orderIndex: 0,
              blockType: 'rehab',
              sets: 3,
              prescription: '12 reps por lado',
              restSeconds: 45,
              coachNote: 'Pelvis quieta y control al bajar.',
              safetyGuardrail: 'Si el dolor supera 2/10 detener.',
              exercise: PlanExerciseRef(
                id: 'ex-clam-1',
                slug: 'clamshell-base',
                name: 'Clamshell acostado (base)',
                familySlug: 'clamshell',
                variantLabel: 'Base sin carga',
                progressionLevel: 1,
                trackingType: 'reps',
                isUnilateral: true,
                muscleGroup: 'gluteos',
                primaryMuscles: ['glúteo medio', 'rotadores de cadera'],
                secondaryMuscles: ['core lateral'],
                mediaPath: '/media/exercises/clamshell-base.webp',
              ),
            ),
          ],
        ),
      ],
    );
    _currentPlan = created;
    return Result.ok(created);
  }

  @override
  Future<Result<TrainingPlan>> getCurrentPlan() async {
    final plan = _currentPlan;
    if (plan == null) {
      return Result.error(
        ApiException('Todavía no tienes un plan generado.', statusCode: 404),
      );
    }
    return Result.ok(plan);
  }

  @override
  Future<Result<TrainingPlan>> advanceNextWeek() async {
    final current = _currentPlan;
    if (current == null) {
      return Result.error(ApiException('Sin plan activo.', statusCode: 404));
    }
    final nextWeek = (current.sessions.map((s) => s.weekNumber).fold<int>(1, (a, b) => a > b ? a : b)) + 1;
    _currentPlan = TrainingPlan(
      id: current.id,
      userId: current.userId,
      version: current.version + 1,
      status: current.status,
      title: 'Semana $nextWeek · ${current.title}',
      coachSummary: current.coachSummary,
      safetyBanner: current.safetyBanner,
      macroPhases: current.macroPhases,
      weeklyFocus: current.weeklyFocus,
      sourceAgentKey: 'strength_progression',
      sourceAgentVersion: 1,
      generationMode: 'fallback',
      isCurrent: true,
      createdAt: DateTime.now(),
      sessions: current.sessions
          .map(
            (s) => TrainingSession(
              id: '${s.id}-w$nextWeek',
              planId: s.planId,
              weekNumber: nextWeek,
              weekday: s.weekday,
              dayOrder: s.dayOrder,
              sessionType: s.sessionType,
              title: s.title,
              objective: s.objective,
              estimatedMinutes: s.estimatedMinutes,
              targetRpe: s.targetRpe,
              status: 'planned',
              items: s.items,
            ),
          )
          .toList(),
    );
    return Result.ok(_currentPlan!);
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
    final plan = _currentPlan;
    if (plan == null) {
      return Result.error(ApiException('Plan no encontrado.', statusCode: 404));
    }
    TrainingSession? updatedSession;
    final nextSessions = plan.sessions.map((s) {
      if (s.id != sessionId) return s;
      updatedSession = TrainingSession(
        id: s.id,
        planId: s.planId,
        weekNumber: s.weekNumber,
        weekday: s.weekday,
        dayOrder: s.dayOrder,
        sessionType: s.sessionType,
        title: s.title,
        objective: s.objective,
        estimatedMinutes: s.estimatedMinutes,
        targetRpe: s.targetRpe,
        status: status,
        completedAt: DateTime.now(),
        athleteRpe: rpe,
        athletePainLevel: painLevel,
        athleteNextIntensity: nextIntensity,
        athleteNotes: notes,
        items: s.items,
      );
      return updatedSession!;
    }).toList();

    if (updatedSession == null) {
      return Result.error(ApiException('Sesión no encontrada.', statusCode: 404));
    }
    _currentPlan = TrainingPlan(
      id: plan.id,
      userId: plan.userId,
      version: plan.version,
      status: plan.status,
      title: plan.title,
      coachSummary: plan.coachSummary,
      safetyBanner: plan.safetyBanner,
      macroPhases: plan.macroPhases,
      weeklyFocus: plan.weeklyFocus,
      sourceAgentKey: plan.sourceAgentKey,
      sourceAgentVersion: plan.sourceAgentVersion,
      generationMode: plan.generationMode,
      isCurrent: plan.isCurrent,
      createdAt: plan.createdAt,
      sessions: nextSessions,
    );
    if (status == 'completed') {
      _zoneScores['glutes'] = ((_zoneScores['glutes'] ?? 0) + 3.5).clamp(0.0, 100.0);
      _zoneSessions['glutes'] = (_zoneSessions['glutes'] ?? 0) + 1;
      _zoneScores['core'] = ((_zoneScores['core'] ?? 0) + 1.4).clamp(0.0, 100.0);
      _zoneSessions['core'] = (_zoneSessions['core'] ?? 0) + 1;
    }
    return Result.ok(updatedSession!);
  }

  @override
  Future<Result<List<PlanExerciseRef>>> listExercises({
    String? muscleGroup,
    String? libraryCategory,
  }) async {
    const sample = <PlanExerciseRef>[
      PlanExerciseRef(
        id: 'ex-lib-1',
        slug: 'jump-rope-basic-bounce',
        name: 'Salto de cuerda básico',
        progressionLevel: 1,
        trackingType: 'time_seconds',
        isUnilateral: false,
        muscleGroup: 'cardio',
        primaryMuscles: ['pantorrillas', 'sóleo'],
        libraryCategories: ['cardio', 'conditioning'],
        impactLevel: 'moderate',
        cues: 'Despega 2-3 cm en puntas con muñecas rápidas.',
      ),
      PlanExerciseRef(
        id: 'ex-lib-2',
        slug: 'frog-rockers-mobility',
        name: 'Frog Rockers (Movilidad de cadera)',
        progressionLevel: 1,
        trackingType: 'reps',
        isUnilateral: false,
        muscleGroup: 'gluteos',
        primaryMuscles: ['aductores', 'cápsula de cadera'],
        libraryCategories: ['mobility'],
        impactLevel: 'low',
        cues: 'Rodillas abiertas en 90°; balancea cadera atrás sin arquear lumbar.',
      ),
    ];
    return const Result.ok(sample);
  }

  @override
  Future<Result<List<PlanExerciseRef>>> listItemAlternatives(String itemId) async {
    return listExercises();
  }

  @override
  Future<Result<TrainingSessionItem>> substituteSessionItem(
    String itemId,
    String exerciseId,
  ) async {
    return const Result.ok(
      TrainingSessionItem(
        id: 'item-sub',
        orderIndex: 0,
        blockType: 'main',
        sets: 3,
        prescription: '10 reps',
        restSeconds: 60,
        exercise: PlanExerciseRef(
          id: 'ex-lib-2',
          slug: 'frog-rockers-mobility',
          name: 'Frog Rockers (Movilidad de cadera)',
          progressionLevel: 1,
          trackingType: 'reps',
          isUnilateral: false,
        ),
      ),
    );
  }

  @override
  Future<Result<CoachChatReply>> chatWithCoach(String message) async {
    return Result.ok(
      CoachChatReply(
        reply: 'Respuesta IA para: $message',
        agentKey: 'coach_chat',
        generationMode: 'fallback',
      ),
    );
  }

  @override
  Future<Result<WeeklyReview>> getWeeklyReview() async {
    return const Result.ok(
      WeeklyReview(
        summary: 'Buen progreso esta semana.',
        highlights: ['Adherencia semanal: 2/4 sesiones completadas.'],
        recommendations: ['Refuerza Piernas la próxima semana.'],
        completedSessions: 2,
        totalSessions: 4,
        agentKey: 'weekly_reviewer',
        generationMode: 'fallback',
      ),
    );
  }

  @override
  Future<Result<ReadinessToday>> getTodayReadiness() async {
    return Result.ok(
      ReadinessToday(
        checkin: _lastCheckin,
        decision: _lastDecision,
      ),
    );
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
    final now = DateTime.now();
    final checkin = AthleteCheckin(
      id: 'checkin-${now.microsecondsSinceEpoch}',
      painNow: painNow,
      pain24h: pain24h,
      sleepHours: sleepHours,
      fatigue: fatigue,
      note: note,
      injuryTagId: injuryTagId,
      sessionId: sessionId,
      recordedAt: now,
    );
    final maxPain = [painNow, pain24h ?? 0].reduce((a, b) => a > b ? a : b);
    final String decision;
    final String reason;
    if (maxPain >= 6) {
      decision = 'seek_medical';
      reason = 'Dolor alto reportado: consulta médica antes de entrenar.';
    } else if (maxPain >= 4) {
      decision = 'hold_all';
      reason = 'Dolor moderado: descanso y reevaluación en 24 h.';
    } else if (maxPain >= 3) {
      decision = 'hold_running';
      reason = 'Dolor al moverse: hoy sin carrera, trabajo protector.';
    } else if ((fatigue ?? 0) >= 7 || (sleepHours ?? 8) < 5) {
      decision = 'go_reduced';
      reason = 'Descanso bajo: bajamos volumen e intensidad.';
    } else {
      decision = 'go';
      reason = 'Sin señales de riesgo hoy.';
    }
    _lastCheckin = checkin;
    _lastDecision = ReadinessDecisionInfo(
      decision: decision,
      reason: reason,
      createdAt: now,
    );
    return Result.ok(
      CheckinResult(
        checkin: checkin,
        decision: _lastDecision,
        affectedSessionIds: sessionId != null ? [sessionId] : const [],
        blockedSessionIds:
            decision == 'go' || decision == 'go_reduced' ? const [] : const ['sess-all'],
      ),
    );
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
    final decision = _lastDecision;
    return Result.ok(
      SessionReadinessResult(
        sessionId: sessionId,
        decision: decision?.decision ?? 'go',
        reason: decision?.reason ?? 'Sin señales de riesgo hoy.',
        blocked: decision != null && decision.blocksRunning,
      ),
    );
  }

  @override
  Future<Result<BodyProgressSummary>> getBodyProgress() async {
    const labels = {
      'chest': 'Pecho',
      'shoulders': 'Hombros',
      'arms': 'Brazos',
      'back': 'Espalda',
      'core': 'Core',
      'glutes': 'Glúteos',
      'legs': 'Piernas',
      'cardio': 'Cardio / Base Aeróbica',
    };
    final zones = labels.entries.map((entry) {
      final score = _zoneScores[entry.key] ?? 0.0;
      final count = _zoneSessions[entry.key] ?? 0;
      return BodyMuscleZone(
        zoneKey: entry.key,
        label: entry.value,
        scorePct: score,
        sessionsCount: count,
        totalEffectiveSets: count * 3,
        daysSinceTrained: count > 0 ? 0 : null,
        trend: score > 0 ? 'growing' : 'untrained',
      );
    }).toList();
    final overall = zones.fold<double>(0, (s, z) => s + z.scorePct) / zones.length;
    return Result.ok(
      BodyProgressSummary(
        overallScorePct: overall,
        levelNumber: overall >= 10 ? 2 : 1,
        levelLabel: overall >= 10 ? 'Nivel 2 · En Construcción' : 'Nivel 1 · Despertando',
        totalCompletedSessions: _zoneSessions.values.fold<int>(0, (a, b) => a > b ? a : b),
        decayGraceDays: 7,
        zones: zones,
      ),
    );
  }
}
