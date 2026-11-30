/// Configuración combinada de fuerza (múltiples grupos) + running para un día.
class WeeklyDayCustomConfig {
  const WeeklyDayCustomConfig({
    this.runType = 'auto',
    this.muscleGroups = const [],
    this.notes,
  });

  final String runType;
  final List<String> muscleGroups;
  final String? notes;

  bool get isCustomized =>
      runType != 'auto' ||
      muscleGroups.isNotEmpty ||
      (notes != null && notes!.trim().isNotEmpty);

  WeeklyDayCustomConfig copyWith({
    String? runType,
    List<String>? muscleGroups,
    String? notes,
  }) {
    return WeeklyDayCustomConfig(
      runType: runType ?? this.runType,
      muscleGroups: muscleGroups ?? this.muscleGroups,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    final trimmed = notes?.trim();
    return {
      'run_type': runType,
      'muscle_groups': muscleGroups,
      if (trimmed != null && trimmed.isNotEmpty) 'notes': trimmed,
    };
  }

  factory WeeklyDayCustomConfig.fromJson(Map<String, dynamic> json) {
    return WeeklyDayCustomConfig(
      runType: json['run_type'] as String? ?? 'auto',
      muscleGroups: (json['muscle_groups'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      notes: json['notes'] as String?,
    );
  }
}

/// Preferencias avanzadas de semana: refuerzos diarios, nota libre para IA y splits L-D.
class WeeklyCustomConfig {
  const WeeklyCustomConfig({
    this.dailyAddons = const [],
    this.customRulesNote,
    this.days = const {},
  });

  final List<String> dailyAddons;
  final String? customRulesNote;
  final Map<String, WeeklyDayCustomConfig> days;

  bool get hasAnyCustomization =>
      dailyAddons.isNotEmpty ||
      (customRulesNote != null && customRulesNote!.trim().isNotEmpty) ||
      days.values.any((d) => d.isCustomized);

  WeeklyCustomConfig copyWith({
    List<String>? dailyAddons,
    String? customRulesNote,
    bool clearNote = false,
    Map<String, WeeklyDayCustomConfig>? days,
  }) {
    return WeeklyCustomConfig(
      dailyAddons: dailyAddons ?? this.dailyAddons,
      customRulesNote: clearNote ? null : (customRulesNote ?? this.customRulesNote),
      days: days ?? this.days,
    );
  }

  Map<String, dynamic> toJson() {
    final trimmedNote = customRulesNote?.trim();
    final filteredDays = <String, dynamic>{};
    for (final entry in days.entries) {
      if (entry.value.isCustomized) {
        filteredDays[entry.key] = entry.value.toJson();
      }
    }
    return {
      'daily_addons': dailyAddons,
      'custom_rules_note':
          (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      'days': filteredDays,
    };
  }

  factory WeeklyCustomConfig.fromJson(Object? raw) {
    if (raw is! Map) return const WeeklyCustomConfig();
    final json = raw.map((k, v) => MapEntry(k.toString(), v));
    final rawDays = json['days'];
    final parsedDays = <String, WeeklyDayCustomConfig>{};
    if (rawDays is Map) {
      for (final entry in rawDays.entries) {
        if (entry.value is Map) {
          parsedDays[entry.key.toString()] = WeeklyDayCustomConfig.fromJson(
            (entry.value as Map).map((k, v) => MapEntry(k.toString(), v)),
          );
        }
      }
    }
    return WeeklyCustomConfig(
      dailyAddons: (json['daily_addons'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      customRulesNote: json['custom_rules_note'] as String?,
      days: parsedDays,
    );
  }
}

/// Carrera o evento objetivo de temporada (`A` principal, `B` secundaria, `C` preparatoria).
class RaceEvent {
  const RaceEvent({
    required this.id,
    required this.distance,
    required this.priority,
    this.eventName,
    this.eventDate,
    this.notes,
  });

  final String id;
  final String? eventName;
  final String distance;
  final DateTime? eventDate;
  final String priority;
  final String? notes;

  factory RaceEvent.fromJson(Map<String, dynamic> json) {
    return RaceEvent(
      id: json['id'] as String,
      eventName: json['event_name'] as String?,
      distance: json['distance'] as String,
      eventDate: UserProfile._toDate(json['event_date']),
      priority: json['priority'] as String? ?? 'A',
      notes: json['notes'] as String?,
    );
  }
}

/// Perfil completo del atleta híbrido (`/users/me/profile`).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.userId,
    required this.onboardingStep,
    required this.onboardingCompleted,
    this.birthDate,
    this.biologicalSex,
    this.heightCm,
    this.weightKg,
    this.primaryGoal,
    this.trainingWhy,
    this.coachingTone,
    this.intensityPreference = 'balanced',
    this.targetRaceDistance,
    this.targetRaceDate,
    this.yearsTraining,
    this.strengthExperience,
    this.runningExperience,
    this.strengthDaysPerWeek,
    this.runningDaysPerWeek,
    this.strengthWeekdays = const [],
    this.runningWeekdays = const [],
    this.weekdayFocusMap = const {},
    this.weeklyCustomConfig = const WeeklyCustomConfig(),
    this.sessionDurationMinutes,
    this.preferredTrainingWindow,
    this.timezone,
    this.trainingLocation,
    this.avgSleepHours,
    this.sleepQuality,
    this.occupationActivityLevel,
    this.nutritionFocus,
    this.dietaryRestrictions,
    this.cityAltitudeMeters,
    this.preferredUnits = 'metric',
    this.notesForAi,
    this.parqChestPain,
    this.parqDizziness,
    this.parqHeartCondition,
    this.parqBoneJointIssue,
    this.parqMedicalAdvice,
    this.medicalClearanceRequired = false,
    this.parqCompletedAt,
    this.termsAcceptedAt,
    this.aiDataConsentAt,
    this.menstrualTrackingEnabled = false,
    this.menstrualCycleLengthDays,
    this.menstrualCycleNotes,
  });

  final String id;
  final String userId;
  final int onboardingStep;
  final bool onboardingCompleted;
  final DateTime? birthDate;
  final String? biologicalSex;
  final double? heightCm;
  final double? weightKg;
  final String? primaryGoal;
  final String? trainingWhy;
  final String? coachingTone;
  final String intensityPreference;
  final String? targetRaceDistance;
  final DateTime? targetRaceDate;
  final int? yearsTraining;
  final String? strengthExperience;
  final String? runningExperience;
  final int? strengthDaysPerWeek;
  final int? runningDaysPerWeek;
  final List<String> strengthWeekdays;
  final List<String> runningWeekdays;
  final Map<String, String> weekdayFocusMap;
  final WeeklyCustomConfig weeklyCustomConfig;
  final int? sessionDurationMinutes;
  final String? preferredTrainingWindow;
  final String? timezone;
  final String? trainingLocation;
  final double? avgSleepHours;
  final int? sleepQuality;
  final String? occupationActivityLevel;
  final String? nutritionFocus;
  final String? dietaryRestrictions;
  final int? cityAltitudeMeters;
  final String preferredUnits;
  final String? notesForAi;
  final bool? parqChestPain;
  final bool? parqDizziness;
  final bool? parqHeartCondition;
  final bool? parqBoneJointIssue;
  final bool? parqMedicalAdvice;
  final bool medicalClearanceRequired;
  final DateTime? parqCompletedAt;
  final DateTime? termsAcceptedAt;
  final DateTime? aiDataConsentAt;
  final bool menstrualTrackingEnabled;
  final int? menstrualCycleLengthDays;
  final String? menstrualCycleNotes;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      onboardingStep: (json['onboarding_step'] as num?)?.toInt() ?? 0,
      onboardingCompleted: json['onboarding_completed'] as bool? ?? false,
      birthDate: _toDate(json['birth_date']),
      biologicalSex: json['biological_sex'] as String?,
      heightCm: _toDouble(json['height_cm']),
      weightKg: _toDouble(json['weight_kg']),
      primaryGoal: json['primary_goal'] as String?,
      trainingWhy: json['training_why'] as String?,
      coachingTone: json['coaching_tone'] as String?,
      intensityPreference: json['intensity_preference'] as String? ?? 'balanced',
      targetRaceDistance: json['target_race_distance'] as String?,
      targetRaceDate: _toDate(json['target_race_date']),
      yearsTraining: (json['years_training'] as num?)?.toInt(),
      strengthExperience: json['strength_experience'] as String?,
      runningExperience: json['running_experience'] as String?,
      strengthDaysPerWeek: (json['strength_days_per_week'] as num?)?.toInt(),
      runningDaysPerWeek: (json['running_days_per_week'] as num?)?.toInt(),
      strengthWeekdays: _toStringList(json['strength_weekdays']),
      runningWeekdays: _toStringList(json['running_weekdays']),
      weekdayFocusMap: _toStringMap(json['weekday_focus_map']),
      weeklyCustomConfig: WeeklyCustomConfig.fromJson(json['weekly_custom_config']),
      sessionDurationMinutes: (json['session_duration_minutes'] as num?)?.toInt(),
      preferredTrainingWindow: json['preferred_training_window'] as String?,
      timezone: json['timezone'] as String?,
      trainingLocation: json['training_location'] as String?,
      avgSleepHours: _toDouble(json['avg_sleep_hours']),
      sleepQuality: (json['sleep_quality'] as num?)?.toInt(),
      occupationActivityLevel: json['occupation_activity_level'] as String?,
      nutritionFocus: json['nutrition_focus'] as String?,
      dietaryRestrictions: json['dietary_restrictions'] as String?,
      cityAltitudeMeters: (json['city_altitude_meters'] as num?)?.toInt(),
      preferredUnits: json['preferred_units'] as String? ?? 'metric',
      notesForAi: json['notes_for_ai'] as String?,
      parqChestPain: json['parq_chest_pain'] as bool?,
      parqDizziness: json['parq_dizziness'] as bool?,
      parqHeartCondition: json['parq_heart_condition'] as bool?,
      parqBoneJointIssue: json['parq_bone_joint_issue'] as bool?,
      parqMedicalAdvice: json['parq_medical_advice'] as bool?,
      medicalClearanceRequired:
          json['medical_clearance_required'] as bool? ?? false,
      parqCompletedAt: _toDate(json['parq_completed_at']),
      termsAcceptedAt: _toDate(json['terms_accepted_at']),
      aiDataConsentAt: _toDate(json['ai_data_consent_at']),
      menstrualTrackingEnabled:
          json['menstrual_tracking_enabled'] as bool? ?? false,
      menstrualCycleLengthDays:
          (json['menstrual_cycle_length_days'] as num?)?.toInt(),
      menstrualCycleNotes: json['menstrual_cycle_notes'] as String?,
    );
  }

  static double? _toDouble(Object? raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw);
    return null;
  }

  static DateTime? _toDate(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  static List<String> _toStringList(Object? raw) {
    if (raw is List) {
      return raw.whereType<String>().toList();
    }
    return const [];
  }

  static Map<String, String> _toStringMap(Object? raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
    }
    return const {};
  }
}

/// Payload parcial enviado a `PATCH /users/me/profile`.
class UserProfilePatch {
  const UserProfilePatch({
    this.birthDate,
    this.biologicalSex,
    this.heightCm,
    this.weightKg,
    this.primaryGoal,
    this.trainingWhy,
    this.coachingTone,
    this.intensityPreference,
    this.yearsTraining,
    this.strengthExperience,
    this.runningExperience,
    this.strengthDaysPerWeek,
    this.runningDaysPerWeek,
    this.strengthWeekdays,
    this.runningWeekdays,
    this.weekdayFocusMap,
    this.weeklyCustomConfig,
    this.sessionDurationMinutes,
    this.clearSessionDuration = false,
    this.preferredTrainingWindow,
    this.timezone,
    this.trainingLocation,
    this.avgSleepHours,
    this.sleepQuality,
    this.occupationActivityLevel,
    this.nutritionFocus,
    this.dietaryRestrictions,
    this.cityAltitudeMeters,
    this.preferredUnits,
    this.notesForAi,
    this.parqChestPain,
    this.parqDizziness,
    this.parqHeartCondition,
    this.parqBoneJointIssue,
    this.parqMedicalAdvice,
    this.acceptTerms,
    this.acceptAiData,
    this.menstrualTrackingEnabled,
    this.menstrualCycleLengthDays,
    this.menstrualCycleNotes,
    this.onboardingStep,
    this.onboardingCompleted,
  });

  final DateTime? birthDate;
  final String? biologicalSex;
  final double? heightCm;
  final double? weightKg;
  final String? primaryGoal;
  final String? trainingWhy;
  final String? coachingTone;
  final String? intensityPreference;
  final int? yearsTraining;
  final String? strengthExperience;
  final String? runningExperience;
  final int? strengthDaysPerWeek;
  final int? runningDaysPerWeek;
  final List<String>? strengthWeekdays;
  final List<String>? runningWeekdays;
  final Map<String, String>? weekdayFocusMap;
  final WeeklyCustomConfig? weeklyCustomConfig;
  final int? sessionDurationMinutes;
  final bool clearSessionDuration;
  final String? preferredTrainingWindow;
  final String? timezone;
  final String? trainingLocation;
  final double? avgSleepHours;
  final int? sleepQuality;
  final String? occupationActivityLevel;
  final String? nutritionFocus;
  final String? dietaryRestrictions;
  final int? cityAltitudeMeters;
  final String? preferredUnits;
  final String? notesForAi;
  final bool? parqChestPain;
  final bool? parqDizziness;
  final bool? parqHeartCondition;
  final bool? parqBoneJointIssue;
  final bool? parqMedicalAdvice;
  final bool? acceptTerms;
  final bool? acceptAiData;
  final bool? menstrualTrackingEnabled;
  final int? menstrualCycleLengthDays;
  final String? menstrualCycleNotes;
  final int? onboardingStep;
  final bool? onboardingCompleted;

  Map<String, dynamic> toJson() {
    return {
      if (birthDate != null) 'birth_date': _formatDate(birthDate!),
      'biological_sex': ?biologicalSex,
      if (heightCm != null) 'height_cm': heightCm!.toStringAsFixed(2),
      if (weightKg != null) 'weight_kg': weightKg!.toStringAsFixed(2),
      'primary_goal': ?primaryGoal,
      'training_why': ?trainingWhy,
      'coaching_tone': ?coachingTone,
      'intensity_preference': ?intensityPreference,
      'years_training': ?yearsTraining,
      'strength_experience': ?strengthExperience,
      'running_experience': ?runningExperience,
      'strength_days_per_week': ?strengthDaysPerWeek,
      'running_days_per_week': ?runningDaysPerWeek,
      'strength_weekdays': ?strengthWeekdays,
      'running_weekdays': ?runningWeekdays,
      'weekday_focus_map': ?weekdayFocusMap,
      if (weeklyCustomConfig != null)
        'weekly_custom_config': weeklyCustomConfig!.toJson(),
      if (clearSessionDuration)
        'session_duration_minutes': null
      else
        'session_duration_minutes': ?sessionDurationMinutes,
      'preferred_training_window': ?preferredTrainingWindow,
      'timezone': ?timezone,
      'training_location': ?trainingLocation,
      if (avgSleepHours != null)
        'avg_sleep_hours': avgSleepHours!.toStringAsFixed(2),
      'sleep_quality': ?sleepQuality,
      'occupation_activity_level': ?occupationActivityLevel,
      'nutrition_focus': ?nutritionFocus,
      'dietary_restrictions': ?dietaryRestrictions,
      'city_altitude_meters': ?cityAltitudeMeters,
      'preferred_units': ?preferredUnits,
      'notes_for_ai': ?notesForAi,
      'parq_chest_pain': ?parqChestPain,
      'parq_dizziness': ?parqDizziness,
      'parq_heart_condition': ?parqHeartCondition,
      'parq_bone_joint_issue': ?parqBoneJointIssue,
      'parq_medical_advice': ?parqMedicalAdvice,
      'accept_terms': ?acceptTerms,
      'accept_ai_data': ?acceptAiData,
      'menstrual_tracking_enabled': ?menstrualTrackingEnabled,
      'menstrual_cycle_length_days': ?menstrualCycleLengthDays,
      'menstrual_cycle_notes': ?menstrualCycleNotes,
      'onboarding_step': ?onboardingStep,
      'onboarding_completed': ?onboardingCompleted,
    };
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Ítem del catálogo de equipamiento (`/catalogs/equipment`).
class EquipmentItem {
  const EquipmentItem({
    required this.id,
    required this.slug,
    required this.name,
    required this.category,
  });

  final int id;
  final String slug;
  final String name;
  final String category;

  factory EquipmentItem.fromJson(Map<String, dynamic> json) {
    return EquipmentItem(
      id: (json['id'] as num).toInt(),
      slug: json['slug'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
    );
  }
}

/// Etiqueta anatómica o lesión del catálogo (`/catalogs/injuries`).
class InjuryTag {
  const InjuryTag({
    required this.id,
    required this.slug,
    required this.name,
    required this.bodyRegion,
  });

  final int id;
  final String slug;
  final String name;
  final String bodyRegion;

  factory InjuryTag.fromJson(Map<String, dynamic> json) {
    return InjuryTag(
      id: (json['id'] as num).toInt(),
      slug: json['slug'] as String,
      name: json['name'] as String,
      bodyRegion: json['body_region'] as String,
    );
  }
}

/// Limitación o molestia reportada por el usuario (`/users/me/limitations`).
class UserLimitation {
  const UserLimitation({
    required this.id,
    required this.injuryTagId,
    required this.injuryTag,
    required this.severity,
    required this.currentPainLevel,
    required this.isActive,
    required this.reportedAt,
    this.triggersNotes,
    this.resolvedAt,
  });

  final String id;
  final int injuryTagId;
  final InjuryTag injuryTag;
  final String severity;
  final int currentPainLevel;
  final String? triggersNotes;
  final bool isActive;
  final DateTime reportedAt;
  final DateTime? resolvedAt;

  factory UserLimitation.fromJson(Map<String, dynamic> json) {
    return UserLimitation(
      id: json['id'] as String,
      injuryTagId: (json['injury_tag_id'] as num).toInt(),
      injuryTag: InjuryTag.fromJson(json['injury_tag'] as Map<String, dynamic>),
      severity: json['severity'] as String,
      currentPainLevel: (json['current_pain_level'] as num).toInt(),
      triggersNotes: json['triggers_notes'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      reportedAt: DateTime.parse(json['reported_at'] as String),
      resolvedAt: json['resolved_at'] is String
          ? DateTime.tryParse(json['resolved_at'] as String)
          : null,
    );
  }
}

/// Entrada de marca o métrica evolutiva del atleta (`/users/me/metrics`).
class AthleteMetric {
  const AthleteMetric({
    required this.id,
    required this.metricType,
    required this.value,
    required this.unit,
    required this.source,
    required this.recordedAt,
    this.notes,
  });

  final String id;
  final String metricType;
  final double value;
  final String unit;
  final String source;
  final String? notes;
  final DateTime recordedAt;

  factory AthleteMetric.fromJson(Map<String, dynamic> json) {
    return AthleteMetric(
      id: json['id'] as String,
      metricType: json['metric_type'] as String,
      value: UserProfile._toDouble(json['value']) ?? 0,
      unit: json['unit'] as String,
      source: json['source'] as String? ?? 'manual',
      notes: json['notes'] as String?,
      recordedAt: DateTime.parse(json['recorded_at'] as String),
    );
  }
}

/// Vista consolidada de onboarding (`/users/me/onboarding`).
class OnboardingSummary {
  const OnboardingSummary({
    required this.profile,
    required this.equipment,
    required this.limitations,
    required this.metrics,
    this.raceEvents = const [],
  });

  final UserProfile profile;
  final List<EquipmentItem> equipment;
  final List<UserLimitation> limitations;
  final List<AthleteMetric> metrics;
  final List<RaceEvent> raceEvents;

  factory OnboardingSummary.fromJson(Map<String, dynamic> json) {
    return OnboardingSummary(
      profile: UserProfile.fromJson(json['profile'] as Map<String, dynamic>),
      equipment: (json['equipment'] as List<dynamic>? ?? const [])
          .map((e) => EquipmentItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      limitations: (json['limitations'] as List<dynamic>? ?? const [])
          .map((e) => UserLimitation.fromJson(e as Map<String, dynamic>))
          .toList(),
      metrics: (json['metrics'] as List<dynamic>? ?? const [])
          .map((e) => AthleteMetric.fromJson(e as Map<String, dynamic>))
          .toList(),
      raceEvents: (json['race_events'] as List<dynamic>? ?? const [])
          .map((e) => RaceEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Serie histórica por tipo de métrica (`/users/me/evolution`).
class MetricEvolutionSeries {
  const MetricEvolutionSeries({
    required this.metricType,
    required this.unit,
    required this.baselineValue,
    required this.latestValue,
    required this.delta,
    required this.count,
    required this.points,
  });

  final String metricType;
  final String unit;
  final double baselineValue;
  final double latestValue;
  final double delta;
  final int count;
  final List<AthleteMetric> points;

  factory MetricEvolutionSeries.fromJson(Map<String, dynamic> json) {
    return MetricEvolutionSeries(
      metricType: json['metric_type'] as String,
      unit: json['unit'] as String,
      baselineValue: UserProfile._toDouble(json['baseline_value']) ?? 0,
      latestValue: UserProfile._toDouble(json['latest_value']) ?? 0,
      delta: UserProfile._toDouble(json['delta']) ?? 0,
      count: (json['count'] as num?)?.toInt() ?? 0,
      points: (json['points'] as List<dynamic>? ?? const [])
          .map((e) => AthleteMetric.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Resumen longitudinal completo del atleta (`/users/me/evolution`).
class AthleteEvolutionSummary {
  const AthleteEvolutionSummary({
    required this.profile,
    required this.weeklyTotalSessions,
    required this.metricSeries,
    required this.limitations,
    this.raceEvents = const [],
  });

  final UserProfile profile;
  final int weeklyTotalSessions;
  final List<MetricEvolutionSeries> metricSeries;
  final List<UserLimitation> limitations;
  final List<RaceEvent> raceEvents;

  factory AthleteEvolutionSummary.fromJson(Map<String, dynamic> json) {
    return AthleteEvolutionSummary(
      profile: UserProfile.fromJson(json['profile'] as Map<String, dynamic>),
      weeklyTotalSessions: (json['weekly_total_sessions'] as num?)?.toInt() ?? 0,
      metricSeries: (json['metric_series'] as List<dynamic>? ?? const [])
          .map((e) => MetricEvolutionSeries.fromJson(e as Map<String, dynamic>))
          .toList(),
      limitations: (json['limitations'] as List<dynamic>? ?? const [])
          .map((e) => UserLimitation.fromJson(e as Map<String, dynamic>))
          .toList(),
      raceEvents: (json['race_events'] as List<dynamic>? ?? const [])
          .map((e) => RaceEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
