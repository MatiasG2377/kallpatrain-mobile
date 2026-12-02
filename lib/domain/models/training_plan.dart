/// Macro-fase de progresión generada por el agente IA.
class MacroPhase {
  const MacroPhase({
    required this.phaseNumber,
    required this.name,
    required this.weeks,
    required this.focus,
  });

  final int phaseNumber;
  final String name;
  final String weeks;
  final String focus;

  factory MacroPhase.fromJson(Map<String, dynamic> json) {
    return MacroPhase(
      phaseNumber: (json['phase_number'] as num?)?.toInt() ?? 1,
      name: json['name'] as String? ?? 'Fase',
      weeks: json['weeks'] as String? ?? 'Semanas 1-4',
      focus: json['focus'] as String? ?? '',
    );
  }
}

/// Referencia ligera del ejercicio del catálogo con músculos trabajados y clip animado `.webp`.
class PlanExerciseRef {
  const PlanExerciseRef({
    required this.id,
    required this.slug,
    required this.name,
    this.description,
    required this.progressionLevel,
    required this.trackingType,
    required this.isUnilateral,
    this.muscleGroup,
    this.bodyRegion,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.emphasisRegion,
    this.libraryCategories = const [],
    this.impactLevel = 'low',
    this.rehabilitation = false,
    this.rehabilitationPhase,
    this.symptomResponse,
    this.homeFriendly = true,
    this.isTechnicalVariant = false,
    this.familySlug,
    this.variantLabel,
    this.mediaPath,
    this.cues,
    this.commonMistakes,
    this.safetyNotes,
  });

  final String id;
  final String slug;
  final String name;
  final String? description;
  final String? familySlug;
  final String? variantLabel;
  final int progressionLevel;
  final String trackingType;
  final bool isUnilateral;
  final String? muscleGroup;
  final String? bodyRegion;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final String? emphasisRegion;
  final List<String> libraryCategories;
  final String impactLevel;
  final bool rehabilitation;
  final int? rehabilitationPhase;
  final String? symptomResponse;
  final bool homeFriendly;
  final bool isTechnicalVariant;
  final String? mediaPath;
  final String? cues;
  final String? commonMistakes;
  final String? safetyNotes;

  factory PlanExerciseRef.fromJson(Map<String, dynamic> json) {
    return PlanExerciseRef(
      id: json['id'] as String,
      slug: json['slug'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      familySlug: json['family_slug'] as String?,
      variantLabel: json['variant_label'] as String?,
      progressionLevel: (json['progression_level'] as num?)?.toInt() ?? 1,
      trackingType: json['tracking_type'] as String? ?? 'reps',
      isUnilateral: json['is_unilateral'] as bool? ?? false,
      muscleGroup: json['muscle_group'] as String?,
      bodyRegion: json['body_region'] as String?,
      primaryMuscles: (json['primary_muscles'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      secondaryMuscles: (json['secondary_muscles'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      emphasisRegion: json['emphasis_region'] as String?,
      libraryCategories:
          (json['library_categories'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toList(),
      impactLevel: json['impact_level'] as String? ?? 'low',
      rehabilitation: json['rehabilitation'] as bool? ?? false,
      rehabilitationPhase: (json['rehabilitation_phase'] as num?)?.toInt(),
      symptomResponse: json['symptom_response'] as String?,
      homeFriendly: json['home_friendly'] as bool? ?? true,
      isTechnicalVariant: json['is_technical_variant'] as bool? ?? false,
      mediaPath: json['media_path'] as String?,
      cues: json['cues'] as String?,
      commonMistakes: json['common_mistakes'] as String?,
      safetyNotes: json['safety_notes'] as String?,
    );
  }
}

/// Registro de serie completada (peso/reps reales).
class WorkoutSetLog {
  const WorkoutSetLog({
    required this.id,
    required this.sessionItemId,
    required this.setNumber,
    this.repsCompleted,
    this.weightKg,
    this.durationSeconds,
    this.notes,
  });

  final String id;
  final String sessionItemId;
  final int setNumber;
  final int? repsCompleted;
  final double? weightKg;
  final int? durationSeconds;
  final String? notes;

  factory WorkoutSetLog.fromJson(Map<String, dynamic> json) {
    return WorkoutSetLog(
      id: json['id'] as String,
      sessionItemId: json['session_item_id'] as String,
      setNumber: (json['set_number'] as num?)?.toInt() ?? 1,
      repsCompleted: (json['reps_completed'] as num?)?.toInt(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      notes: json['notes'] as String?,
    );
  }
}

/// Ítem prescrito dentro de una sesión de entrenamiento.
class TrainingSessionItem {
  const TrainingSessionItem({
    required this.id,
    required this.orderIndex,
    required this.blockType,
    required this.sets,
    required this.prescription,
    required this.restSeconds,
    this.exerciseId,
    this.coachNote,
    this.safetyGuardrail,
    this.exercise,
    this.setLogs = const [],
  });

  final String id;
  final String? exerciseId;
  final int orderIndex;
  final String blockType;
  final int sets;
  final String prescription;
  final int restSeconds;
  final String? coachNote;
  final String? safetyGuardrail;
  final PlanExerciseRef? exercise;
  final List<WorkoutSetLog> setLogs;

  factory TrainingSessionItem.fromJson(Map<String, dynamic> json) {
    return TrainingSessionItem(
      id: json['id'] as String,
      exerciseId: json['exercise_id'] as String?,
      orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
      blockType: json['block_type'] as String? ?? 'main',
      sets: (json['sets'] as num?)?.toInt() ?? 3,
      prescription: json['prescription'] as String? ?? '',
      restSeconds: (json['rest_seconds'] as num?)?.toInt() ?? 60,
      coachNote: json['coach_note'] as String?,
      safetyGuardrail: json['safety_guardrail'] as String?,
      exercise: json['exercise'] != null
          ? PlanExerciseRef.fromJson(json['exercise'] as Map<String, dynamic>)
          : null,
      setLogs: (json['set_logs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(WorkoutSetLog.fromJson)
          .toList(),
    );
  }
}

/// Sesión diaria estructurada (`mon`..`sun`) con estado de check-in del atleta.
class TrainingSession {
  const TrainingSession({
    required this.id,
    required this.planId,
    required this.weekNumber,
    required this.weekday,
    required this.dayOrder,
    required this.sessionType,
    required this.title,
    required this.objective,
    required this.estimatedMinutes,
    required this.targetRpe,
    required this.status,
    required this.items,
    this.completedAt,
    this.athleteRpe,
    this.athletePainLevel,
    this.athleteNextIntensity,
    this.athleteNotes,
    this.readinessDecision,
    this.readinessReason,
    this.readinessBlocked = false,
  });

  final String id;
  final String planId;
  final int weekNumber;
  final String weekday;
  final int dayOrder;
  final String sessionType;
  final String title;
  final String objective;
  final int estimatedMinutes;
  final int targetRpe;
  final String status;
  final DateTime? completedAt;
  final int? athleteRpe;
  final int? athletePainLevel;
  final String? athleteNextIntensity;
  final String? athleteNotes;
  final String? readinessDecision;
  final String? readinessReason;
  final bool readinessBlocked;
  final List<TrainingSessionItem> items;

  factory TrainingSession.fromJson(Map<String, dynamic> json) {
    return TrainingSession(
      id: json['id'] as String,
      planId: json['plan_id'] as String,
      weekNumber: (json['week_number'] as num?)?.toInt() ?? 1,
      weekday: json['weekday'] as String? ?? 'mon',
      dayOrder: (json['day_order'] as num?)?.toInt() ?? 0,
      sessionType: json['session_type'] as String? ?? 'strength',
      title: json['title'] as String? ?? '',
      objective: json['objective'] as String? ?? '',
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 45,
      targetRpe: (json['target_rpe'] as num?)?.toInt() ?? 6,
      status: json['status'] as String? ?? 'planned',
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
      athleteRpe: (json['athlete_rpe'] as num?)?.toInt(),
      athletePainLevel: (json['athlete_pain_level'] as num?)?.toInt(),
      athleteNextIntensity: json['athlete_next_intensity'] as String?,
      athleteNotes: json['athlete_notes'] as String?,
      readinessDecision: json['readiness_decision'] as String?,
      readinessReason: json['readiness_reason'] as String?,
      readinessBlocked: json['readiness_blocked'] as bool? ?? false,
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((e) => TrainingSessionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Plan estructurado inicial y semana 1 generado por el agente de IA.
class TrainingPlan {
  const TrainingPlan({
    required this.id,
    required this.userId,
    required this.version,
    required this.status,
    required this.title,
    required this.coachSummary,
    required this.macroPhases,
    required this.weeklyFocus,
    required this.sourceAgentKey,
    required this.sourceAgentVersion,
    required this.generationMode,
    required this.isCurrent,
    required this.createdAt,
    required this.sessions,
    this.safetyBanner,
  });

  final String id;
  final String userId;
  final int version;
  final String status;
  final String title;
  final String coachSummary;
  final String? safetyBanner;
  final List<MacroPhase> macroPhases;
  final String weeklyFocus;
  final String sourceAgentKey;
  final int sourceAgentVersion;
  final String generationMode;
  final bool isCurrent;
  final DateTime createdAt;
  final List<TrainingSession> sessions;

  bool get needsMedicalClearance => status == 'needs_clearance';

  factory TrainingPlan.fromJson(Map<String, dynamic> json) {
    return TrainingPlan(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      version: (json['version'] as num?)?.toInt() ?? 1,
      status: json['status'] as String? ?? 'active',
      title: json['title'] as String? ?? 'Tu Plan Híbrido',
      coachSummary: json['coach_summary'] as String? ?? '',
      safetyBanner: json['safety_banner'] as String?,
      macroPhases: (json['macro_phases'] as List<dynamic>? ?? const [])
          .map((e) => MacroPhase.fromJson(e as Map<String, dynamic>))
          .toList(),
      weeklyFocus: json['weekly_focus'] as String? ?? '',
      sourceAgentKey: json['source_agent_key'] as String? ?? 'weekly_plan_architect',
      sourceAgentVersion: (json['source_agent_version'] as num?)?.toInt() ?? 1,
      generationMode: json['generation_mode'] as String? ?? 'fallback',
      isCurrent: json['is_current'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      sessions: (json['sessions'] as List<dynamic>? ?? const [])
          .map((e) => TrainingSession.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Estado de fuerza/estímulo de una zona muscular para el mapa anatómico gamificado.
class BodyMuscleZone {
  const BodyMuscleZone({
    required this.zoneKey,
    required this.label,
    required this.scorePct,
    required this.sessionsCount,
    required this.totalEffectiveSets,
    required this.trend,
    this.daysSinceTrained,
    this.lastTrainedAt,
  });

  final String zoneKey;
  final String label;
  final double scorePct;
  final int sessionsCount;
  final int totalEffectiveSets;
  final int? daysSinceTrained;
  final String trend; // growing | active | decaying | untrained
  final DateTime? lastTrainedAt;

  factory BodyMuscleZone.fromJson(Map<String, dynamic> json) {
    return BodyMuscleZone(
      zoneKey: json['zone_key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      scorePct: (json['score_pct'] as num?)?.toDouble() ?? 0.0,
      sessionsCount: (json['sessions_count'] as num?)?.toInt() ?? 0,
      totalEffectiveSets: (json['total_effective_sets'] as num?)?.toInt() ?? 0,
      daysSinceTrained: (json['days_since_trained'] as num?)?.toInt(),
      trend: json['trend'] as String? ?? 'untrained',
      lastTrainedAt: json['last_trained_at'] != null
          ? DateTime.tryParse(json['last_trained_at'] as String)
          : null,
    );
  }
}

/// Resumen corporal gamificado con nivel del atleta y zonas porcentuales.
class BodyProgressSummary {
  const BodyProgressSummary({
    required this.overallScorePct,
    required this.levelNumber,
    required this.levelLabel,
    required this.totalCompletedSessions,
    required this.decayGraceDays,
    required this.zones,
  });

  final double overallScorePct;
  final int levelNumber;
  final String levelLabel;
  final int totalCompletedSessions;
  final int decayGraceDays;
  final List<BodyMuscleZone> zones;

  factory BodyProgressSummary.fromJson(Map<String, dynamic> json) {
    return BodyProgressSummary(
      overallScorePct: (json['overall_score_pct'] as num?)?.toDouble() ?? 0.0,
      levelNumber: (json['level_number'] as num?)?.toInt() ?? 1,
      levelLabel: json['level_label'] as String? ?? 'Nivel 1 · Despertando',
      totalCompletedSessions:
          (json['total_completed_sessions'] as num?)?.toInt() ?? 0,
      decayGraceDays: (json['decay_grace_days'] as num?)?.toInt() ?? 7,
      zones: (json['zones'] as List<dynamic>? ?? const [])
          .map((e) => BodyMuscleZone.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
