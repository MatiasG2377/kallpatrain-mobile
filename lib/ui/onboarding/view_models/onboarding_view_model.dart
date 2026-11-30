import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/onboarding_draft_storage.dart';
import '../../../domain/models/onboarding_summary.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Estado editable en línea para cada zona anatómica sin botón extra de confirmación.
class InlineLimitationDraft {
  InlineLimitationDraft({
    required this.tag,
    this.selected = false,
    this.isActive = true,
    this.severity = 'mild',
    this.painLevel = 2,
    this.notes = '',
    this.persistedId,
  });

  final InjuryTag tag;
  bool selected;
  bool isActive;
  String severity;
  int painLevel;
  String notes;
  String? persistedId;
}

/// ViewModel de los 6 pasos desahogados del onboarding con autoguardado local.
class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel({
    required this.athleteRepository,
    required this.authRepository,
    required this.draftStorage,
    this.isEditing = false,
  }) {
    loadWorkspace = Command0(_loadWorkspace)..execute();
    saveAndNext = Command0(_saveAndNext);
    saveAndExitEdit = Command0(_saveAndExitEdit);
    addRaceEvent = Command1(_addRaceEvent);
    removeRaceEvent = Command1(_removeRaceEvent);
  }

  final AthleteRepository athleteRepository;
  final AuthRepository authRepository;
  final OnboardingDraftStorage draftStorage;
  final bool isEditing;

  static const int totalSteps = 6;

  late final Command0<void> loadWorkspace;
  late final Command0<bool> saveAndNext;
  late final Command0<bool> saveAndExitEdit;
  late final Command1<void, ({String distance, String priority, String? name, DateTime? date})>
      addRaceEvent;
  late final Command1<void, String> removeRaceEvent;

  int _currentStep = 0;
  int get currentStep => _currentStep;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _draftSavedIndicator = false;
  bool get draftSavedIndicator => _draftSavedIndicator;

  List<EquipmentItem> _equipmentCatalog = const [];
  List<EquipmentItem> get equipmentCatalog => _equipmentCatalog;

  List<InjuryTag> _injuryCatalog = const [];
  List<InjuryTag> get injuryCatalog => _injuryCatalog;

  // Paso 1: Sobre ti
  String preferredUnits = 'metric';
  DateTime? birthDate;
  String? biologicalSex;
  double? heightCm;
  double? weightKg;
  int cityAltitudeMeters = 0;

  // Paso 2: Motivación, meta y temporada
  String primaryGoal = 'hybrid_performance';
  String trainingWhy = '';
  String coachingTone = 'motivational';
  String intensityPreference = 'balanced';
  List<RaceEvent> raceEvents = const [];

  // Paso 3: Semana real y estilo de vida
  int yearsTraining = 0;
  String strengthExperience = 'beginner';
  String runningExperience = 'beginner';
  final Set<String> strengthWeekdays = <String>{'mon', 'thu'};
  final Set<String> runningWeekdays = <String>{'tue', 'sat'};
  final Map<String, String> weekdayFocusMap = <String, String>{};
  WeeklyCustomConfig weeklyCustomConfig = const WeeklyCustomConfig();
  int? sessionDurationMinutes;
  String preferredTrainingWindow = 'morning';
  String athleteTimezone = 'America/Lima';
  double avgSleepHours = 7.0;
  int sleepQuality = 3;
  String occupationActivityLevel = 'sedentary';
  String nutritionFocus = 'balanced';
  String dietaryRestrictions = '';

  // Paso 4: Lugar y equipo
  String trainingLocation = 'home';
  final Set<int> selectedEquipmentIds = <int>{};

  // Paso 5: PAR-Q, molestias inline y ciclo opcional
  bool parqChestPain = false;
  bool parqDizziness = false;
  bool parqHeartCondition = false;
  bool parqBoneJointIssue = false;
  bool parqMedicalAdvice = false;
  final Map<int, InlineLimitationDraft> inlineLimitations = {};
  bool menstrualTrackingEnabled = false;
  int? menstrualCycleLengthDays = 28;
  String menstrualCycleNotes = '';

  // Paso 6: Marcas adaptativas, notas y consentimiento
  double? weeklyRunKm;
  double? best5kMinutes;
  int? restingHr;
  double? squatKg;
  double? benchKg;
  double? deadliftKg;
  String notesForAi = '';
  bool acceptTerms = false;
  bool acceptAiData = false;

  final Map<String, double> _initialMetricValues = <String, double>{};
  final Set<String> _persistedLimitationIds = <String>{};
  Timer? _draftDebounce;

  String get _draftUserId => authRepository.session?.user.id ?? 'anon';

  bool get medicalClearanceRequired =>
      parqChestPain ||
      parqDizziness ||
      parqHeartCondition ||
      parqBoneJointIssue ||
      parqMedicalAdvice;

  bool get showAdvancedMetrics =>
      strengthExperience != 'beginner' || runningExperience != 'beginner';

  bool get isBusy =>
      saveAndNext.running ||
      saveAndExitEdit.running ||
      addRaceEvent.running ||
      removeRaceEvent.running;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void goToPreviousStep() {
    if (_currentStep == 0 || isBusy) return;
    clearError();
    _currentStep -= 1;
    _scheduleDraftSave();
    notifyListeners();
  }

  void jumpToStep(int step) {
    if (isBusy || step < 0 || step >= totalSteps) return;
    if (!isEditing && step > _currentStep) return;
    clearError();
    _currentStep = step;
    _scheduleDraftSave();
    notifyListeners();
  }

  void updateField(VoidCallback apply) {
    clearError();
    apply();
    _scheduleDraftSave();
    notifyListeners();
  }

  void toggleWeekday({required bool isStrength, required String code}) {
    updateField(() {
      final target = isStrength ? strengthWeekdays : runningWeekdays;
      if (!target.add(code)) {
        target.remove(code);
        if (!strengthWeekdays.contains(code) && !runningWeekdays.contains(code)) {
          weekdayFocusMap.remove(code);
        }
      }
    });
  }

  void setDayFocus(String dayCode, String focus) {
    updateField(() {
      if (focus == 'auto') {
        weekdayFocusMap.remove(dayCode);
      } else {
        weekdayFocusMap[dayCode] = focus;
        if (focus == 'run_easy' || focus == 'run_long') {
          runningWeekdays.add(dayCode);
        } else if (focus == 'hybrid') {
          strengthWeekdays.add(dayCode);
          runningWeekdays.add(dayCode);
        } else {
          strengthWeekdays.add(dayCode);
        }
      }
    });
  }

  void setWeeklyCustomConfig(WeeklyCustomConfig config) {
    updateField(() {
      weeklyCustomConfig = config;
      for (final entry in config.days.entries) {
        if (entry.value.muscleGroups.isNotEmpty) {
          strengthWeekdays.add(entry.key);
        }
        if (entry.value.runType != 'auto' && entry.value.runType != 'none') {
          runningWeekdays.add(entry.key);
        }
      }
    });
  }

  void toggleEquipment(int id) {
    updateField(() {
      if (!selectedEquipmentIds.add(id)) {
        selectedEquipmentIds.remove(id);
      }
    });
  }

  void selectBodyweightOnly() {
    updateField(() {
      selectedEquipmentIds.clear();
      for (final item in _equipmentCatalog) {
        if (item.slug == 'bodyweight') {
          selectedEquipmentIds.add(item.id);
        }
      }
    });
  }

  void selectBasicGymPreset() {
    updateField(() {
      selectedEquipmentIds.clear();
      for (final item in _equipmentCatalog) {
        if (item.category == 'strength' || item.slug == 'treadmill') {
          selectedEquipmentIds.add(item.id);
        }
      }
    });
  }

  void toggleInlineLimitation(int tagId) {
    updateField(() {
      final draft = inlineLimitations[tagId];
      if (draft != null) {
        draft.selected = !draft.selected;
      }
    });
  }

  Future<Result<void>> _loadWorkspace() async {
    final result = await athleteRepository.loadOnboardingWorkspace();
    switch (result) {
      case Ok(:final value):
        _equipmentCatalog = value.equipmentCatalog;
        _injuryCatalog = value.injuryCatalog;
        _hydrateFromSummary(value.summary);
        if (!isEditing) {
          final draft = await draftStorage.readDraft(_draftUserId);
          if (draft != null) {
            _applyLocalDraft(draft);
          }
        }
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = error is ApiException
            ? error.message
            : 'No se pudo cargar tu configuración inicial.';
        notifyListeners();
        return Result.error(error);
    }
  }

  void _hydrateFromSummary(OnboardingSummary summary) {
    final p = summary.profile;
    preferredUnits = p.preferredUnits;
    birthDate = p.birthDate;
    biologicalSex = p.biologicalSex;
    heightCm = p.heightCm;
    weightKg = p.weightKg;
    cityAltitudeMeters = p.cityAltitudeMeters ?? 0;

    primaryGoal = p.primaryGoal ?? 'hybrid_performance';
    trainingWhy = p.trainingWhy ?? '';
    coachingTone = p.coachingTone ?? 'motivational';
    intensityPreference = p.intensityPreference;
    raceEvents = List<RaceEvent>.of(summary.raceEvents);

    yearsTraining = p.yearsTraining ?? 0;
    strengthExperience = p.strengthExperience ?? 'beginner';
    runningExperience = p.runningExperience ?? 'beginner';
    if (p.strengthWeekdays.isNotEmpty || p.onboardingStep >= 3) {
      strengthWeekdays
        ..clear()
        ..addAll(p.strengthWeekdays);
    }
    if (p.runningWeekdays.isNotEmpty || p.onboardingStep >= 3) {
      runningWeekdays
        ..clear()
        ..addAll(p.runningWeekdays);
    }
    weekdayFocusMap
      ..clear()
      ..addAll(p.weekdayFocusMap);
    weeklyCustomConfig = p.weeklyCustomConfig;
    sessionDurationMinutes = p.sessionDurationMinutes;
    preferredTrainingWindow = p.preferredTrainingWindow ?? 'morning';
    athleteTimezone = p.timezone ?? 'America/Lima';
    avgSleepHours = p.avgSleepHours ?? 7.0;
    sleepQuality = p.sleepQuality ?? 3;
    occupationActivityLevel = p.occupationActivityLevel ?? 'sedentary';
    nutritionFocus = p.nutritionFocus ?? 'balanced';
    dietaryRestrictions = p.dietaryRestrictions ?? '';

    trainingLocation = p.trainingLocation ?? 'home';
    selectedEquipmentIds
      ..clear()
      ..addAll(summary.equipment.map((e) => e.id));
    if (selectedEquipmentIds.isEmpty) {
      for (final item in _equipmentCatalog) {
        if (item.slug == 'bodyweight') {
          selectedEquipmentIds.add(item.id);
        }
      }
    }

    parqChestPain = p.parqChestPain ?? false;
    parqDizziness = p.parqDizziness ?? false;
    parqHeartCondition = p.parqHeartCondition ?? false;
    parqBoneJointIssue = p.parqBoneJointIssue ?? false;
    parqMedicalAdvice = p.parqMedicalAdvice ?? false;
    menstrualTrackingEnabled = p.menstrualTrackingEnabled;
    menstrualCycleLengthDays = p.menstrualCycleLengthDays ?? 28;
    menstrualCycleNotes = p.menstrualCycleNotes ?? '';

    inlineLimitations.clear();
    _persistedLimitationIds.clear();
    final existingByTag = <int, UserLimitation>{};
    for (final lim in summary.limitations) {
      existingByTag.putIfAbsent(lim.injuryTagId, () => lim);
      _persistedLimitationIds.add(lim.id);
    }
    for (final tag in _injuryCatalog) {
      final existing = existingByTag[tag.id];
      inlineLimitations[tag.id] = InlineLimitationDraft(
        tag: tag,
        selected: existing != null,
        isActive: existing?.isActive ?? true,
        severity: existing?.severity ?? 'mild',
        painLevel: existing?.currentPainLevel ?? 2,
        notes: existing?.triggersNotes ?? '',
        persistedId: existing?.id,
      );
    }

    notesForAi = p.notesForAi ?? '';
    acceptTerms = p.termsAcceptedAt != null;
    acceptAiData = p.aiDataConsentAt != null;

    _initialMetricValues.clear();
    for (final metric in summary.metrics) {
      switch (metric.metricType) {
        case 'weekly_run_km':
          weeklyRunKm ??= metric.value;
          _initialMetricValues.putIfAbsent('weekly_run_km', () => metric.value);
        case 'best_5k_seconds':
          best5kMinutes ??= metric.value / 60;
          _initialMetricValues.putIfAbsent('best_5k_seconds', () => metric.value);
        case 'resting_hr':
          restingHr ??= metric.value.round();
          _initialMetricValues.putIfAbsent('resting_hr', () => metric.value);
        case 'squat_1rm_kg':
          squatKg ??= metric.value;
          _initialMetricValues.putIfAbsent('squat_1rm_kg', () => metric.value);
        case 'bench_1rm_kg':
          benchKg ??= metric.value;
          _initialMetricValues.putIfAbsent('bench_1rm_kg', () => metric.value);
        case 'deadlift_1rm_kg':
          deadliftKg ??= metric.value;
          _initialMetricValues.putIfAbsent('deadlift_1rm_kg', () => metric.value);
      }
    }

    if (!isEditing) {
      _currentStep = p.onboardingStep.clamp(0, totalSteps - 1);
    }
  }

  void _scheduleDraftSave() {
    if (isEditing) return;
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 300), _persistLocalDraft);
  }

  Future<void> _persistLocalDraft() async {
    if (isEditing) return;
    final draft = <String, dynamic>{
      'currentStep': _currentStep,
      'preferredUnits': preferredUnits,
      if (birthDate != null) 'birthDate': birthDate!.toIso8601String(),
      'biologicalSex': biologicalSex,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'cityAltitudeMeters': cityAltitudeMeters,
      'primaryGoal': primaryGoal,
      'trainingWhy': trainingWhy,
      'coachingTone': coachingTone,
      'intensityPreference': intensityPreference,
      'yearsTraining': yearsTraining,
      'strengthExperience': strengthExperience,
      'runningExperience': runningExperience,
      'strengthWeekdays': strengthWeekdays.toList(),
      'runningWeekdays': runningWeekdays.toList(),
      'weekdayFocusMap': weekdayFocusMap,
      'weeklyCustomConfig': weeklyCustomConfig.toJson(),
      'sessionDurationMinutes': sessionDurationMinutes,
      'preferredTrainingWindow': preferredTrainingWindow,
      'avgSleepHours': avgSleepHours,
      'sleepQuality': sleepQuality,
      'occupationActivityLevel': occupationActivityLevel,
      'nutritionFocus': nutritionFocus,
      'dietaryRestrictions': dietaryRestrictions,
      'trainingLocation': trainingLocation,
      'selectedEquipmentIds': selectedEquipmentIds.toList(),
      'parqChestPain': parqChestPain,
      'parqDizziness': parqDizziness,
      'parqHeartCondition': parqHeartCondition,
      'parqBoneJointIssue': parqBoneJointIssue,
      'parqMedicalAdvice': parqMedicalAdvice,
      'inlineLimitations': inlineLimitations.values
          .where((d) => d.selected)
          .map(
            (d) => {
              'tagId': d.tag.id,
              'isActive': d.isActive,
              'severity': d.severity,
              'painLevel': d.painLevel,
              'notes': d.notes,
            },
          )
          .toList(),
      'menstrualTrackingEnabled': menstrualTrackingEnabled,
      'menstrualCycleLengthDays': menstrualCycleLengthDays,
      'menstrualCycleNotes': menstrualCycleNotes,
      'weeklyRunKm': weeklyRunKm,
      'best5kMinutes': best5kMinutes,
      'restingHr': restingHr,
      'squatKg': squatKg,
      'benchKg': benchKg,
      'deadliftKg': deadliftKg,
      'notesForAi': notesForAi,
      'acceptTerms': acceptTerms,
      'acceptAiData': acceptAiData,
    };
    await draftStorage.saveDraft(_draftUserId, draft);
    if (!_draftSavedIndicator) {
      _draftSavedIndicator = true;
      notifyListeners();
    }
  }

  void _applyLocalDraft(Map<String, dynamic> d) {
    if (d['currentStep'] is int) {
      _currentStep = (d['currentStep'] as int).clamp(0, totalSteps - 1);
    }
    preferredUnits = d['preferredUnits'] as String? ?? preferredUnits;
    if (d['birthDate'] is String) {
      birthDate = DateTime.tryParse(d['birthDate'] as String) ?? birthDate;
    }
    biologicalSex = d['biologicalSex'] as String? ?? biologicalSex;
    heightCm = (d['heightCm'] as num?)?.toDouble() ?? heightCm;
    weightKg = (d['weightKg'] as num?)?.toDouble() ?? weightKg;
    cityAltitudeMeters = (d['cityAltitudeMeters'] as num?)?.toInt() ?? cityAltitudeMeters;

    primaryGoal = d['primaryGoal'] as String? ?? primaryGoal;
    trainingWhy = d['trainingWhy'] as String? ?? trainingWhy;
    coachingTone = d['coachingTone'] as String? ?? coachingTone;
    intensityPreference = d['intensityPreference'] as String? ?? intensityPreference;
    yearsTraining = (d['yearsTraining'] as num?)?.toInt() ?? yearsTraining;
    strengthExperience = d['strengthExperience'] as String? ?? strengthExperience;
    runningExperience = d['runningExperience'] as String? ?? runningExperience;
    if (d['strengthWeekdays'] is List) {
      strengthWeekdays
        ..clear()
        ..addAll((d['strengthWeekdays'] as List).whereType<String>());
    }
    if (d['runningWeekdays'] is List) {
      runningWeekdays
        ..clear()
        ..addAll((d['runningWeekdays'] as List).whereType<String>());
    }
    if (d['weekdayFocusMap'] is Map) {
      weekdayFocusMap
        ..clear()
        ..addAll(
          (d['weekdayFocusMap'] as Map).map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ),
        );
    }
    if (d['weeklyCustomConfig'] != null) {
      weeklyCustomConfig = WeeklyCustomConfig.fromJson(d['weeklyCustomConfig']);
    }
    if (d.containsKey('sessionDurationMinutes')) {
      sessionDurationMinutes = (d['sessionDurationMinutes'] as num?)?.toInt();
    }
    preferredTrainingWindow =
        d['preferredTrainingWindow'] as String? ?? preferredTrainingWindow;
    avgSleepHours = (d['avgSleepHours'] as num?)?.toDouble() ?? avgSleepHours;
    sleepQuality = (d['sleepQuality'] as num?)?.toInt() ?? sleepQuality;
    occupationActivityLevel =
        d['occupationActivityLevel'] as String? ?? occupationActivityLevel;
    nutritionFocus = d['nutritionFocus'] as String? ?? nutritionFocus;
    dietaryRestrictions = d['dietaryRestrictions'] as String? ?? dietaryRestrictions;
    trainingLocation = d['trainingLocation'] as String? ?? trainingLocation;
    if (d['selectedEquipmentIds'] is List) {
      selectedEquipmentIds
        ..clear()
        ..addAll((d['selectedEquipmentIds'] as List).whereType<num>().map((e) => e.toInt()));
    }
    parqChestPain = d['parqChestPain'] as bool? ?? parqChestPain;
    parqDizziness = d['parqDizziness'] as bool? ?? parqDizziness;
    parqHeartCondition = d['parqHeartCondition'] as bool? ?? parqHeartCondition;
    parqBoneJointIssue = d['parqBoneJointIssue'] as bool? ?? parqBoneJointIssue;
    parqMedicalAdvice = d['parqMedicalAdvice'] as bool? ?? parqMedicalAdvice;
    if (d['inlineLimitations'] is List) {
      final byId = <int, Map<String, dynamic>>{};
      for (final raw in d['inlineLimitations'] as List) {
        if (raw is Map<String, dynamic> && raw['tagId'] is num) {
          byId[(raw['tagId'] as num).toInt()] = raw;
        }
      }
      for (final entry in inlineLimitations.entries) {
        final saved = byId[entry.key];
        if (saved != null) {
          entry.value
            ..selected = true
            ..isActive = saved['isActive'] as bool? ?? true
            ..severity = saved['severity'] as String? ?? entry.value.severity
            ..painLevel = (saved['painLevel'] as num?)?.toInt() ?? entry.value.painLevel
            ..notes = saved['notes'] as String? ?? '';
        } else if (entry.value.persistedId == null) {
          entry.value.selected = false;
        }
      }
    }
    menstrualTrackingEnabled =
        d['menstrualTrackingEnabled'] as bool? ?? menstrualTrackingEnabled;
    menstrualCycleLengthDays =
        (d['menstrualCycleLengthDays'] as num?)?.toInt() ?? menstrualCycleLengthDays;
    menstrualCycleNotes = d['menstrualCycleNotes'] as String? ?? menstrualCycleNotes;

    weeklyRunKm = (d['weeklyRunKm'] as num?)?.toDouble() ?? weeklyRunKm;
    best5kMinutes = (d['best5kMinutes'] as num?)?.toDouble() ?? best5kMinutes;
    restingHr = (d['restingHr'] as num?)?.toInt() ?? restingHr;
    squatKg = (d['squatKg'] as num?)?.toDouble() ?? squatKg;
    benchKg = (d['benchKg'] as num?)?.toDouble() ?? benchKg;
    deadliftKg = (d['deadliftKg'] as num?)?.toDouble() ?? deadliftKg;
    notesForAi = d['notesForAi'] as String? ?? notesForAi;
    acceptTerms = d['acceptTerms'] as bool? ?? acceptTerms;
    acceptAiData = d['acceptAiData'] as bool? ?? acceptAiData;
  }

  Future<Result<bool>> _saveAndNext() => _saveCurrentStep(advance: true);

  Future<Result<bool>> _saveAndExitEdit() async {
    final res = await _saveCurrentStep(advance: false);
    if (res is Ok<bool>) {
      await authRepository.refreshSession();
      return const Result.ok(true);
    }
    return res;
  }

  Future<Result<bool>> _saveCurrentStep({required bool advance}) async {
    clearError();
    switch (_currentStep) {
      case 0:
        return _saveStep1(advance: advance);
      case 1:
        return _saveStep2(advance: advance);
      case 2:
        return _saveStep3(advance: advance);
      case 3:
        return _saveStep4(advance: advance);
      case 4:
        return _saveStep5(advance: advance);
      case 5:
        return _finishOnboarding();
      default:
        return const Result.ok(false);
    }
  }

  Future<Result<bool>> _saveStep1({required bool advance}) async {
    if (heightCm == null || heightCm! < 50 || heightCm! > 260) {
      _errorMessage = 'Ingresa tu estatura aproximada (entre 50 y 260 cm).';
      notifyListeners();
      return Result.error(Exception(_errorMessage));
    }
    if (weightKg == null || weightKg! < 20 || weightKg! > 350) {
      _errorMessage = 'Ingresa tu peso actual aproximado (entre 20 y 350 kg).';
      notifyListeners();
      return Result.error(Exception(_errorMessage));
    }

    final res = await athleteRepository.updateProfile(
      UserProfilePatch(
        birthDate: birthDate,
        biologicalSex: biologicalSex,
        heightCm: heightCm,
        weightKg: weightKg,
        preferredUnits: preferredUnits,
        cityAltitudeMeters: cityAltitudeMeters,
        onboardingStep: isEditing ? null : 1,
      ),
    );
    return _handleStepSave(res, nextStep: advance ? 1 : _currentStep);
  }

  Future<Result<bool>> _saveStep2({required bool advance}) async {
    final res = await athleteRepository.updateProfile(
      UserProfilePatch(
        primaryGoal: primaryGoal,
        trainingWhy: trainingWhy.trim().isEmpty ? null : trainingWhy.trim(),
        coachingTone: coachingTone,
        onboardingStep: isEditing ? null : 2,
      ),
    );
    return _handleStepSave(res, nextStep: advance ? 2 : _currentStep);
  }

  Future<Result<bool>> _saveStep3({required bool advance}) async {
    final res = await athleteRepository.updateProfile(
      UserProfilePatch(
        yearsTraining: yearsTraining,
        strengthExperience: strengthExperience,
        runningExperience: runningExperience,
        intensityPreference: intensityPreference,
        strengthWeekdays: strengthWeekdays.toList(),
        runningWeekdays: runningWeekdays.toList(),
        weekdayFocusMap: weekdayFocusMap,
        weeklyCustomConfig: weeklyCustomConfig,
        sessionDurationMinutes: sessionDurationMinutes,
        clearSessionDuration: sessionDurationMinutes == null,
        preferredTrainingWindow: preferredTrainingWindow,
        timezone: athleteTimezone,
        avgSleepHours: avgSleepHours,
        sleepQuality: sleepQuality,
        occupationActivityLevel: occupationActivityLevel,
        nutritionFocus: nutritionFocus,
        dietaryRestrictions: dietaryRestrictions.trim().isEmpty
            ? null
            : dietaryRestrictions.trim(),
        onboardingStep: isEditing ? null : 3,
      ),
    );
    return _handleStepSave(res, nextStep: advance ? 3 : _currentStep);
  }

  Future<Result<bool>> _saveStep4({required bool advance}) async {
    final eqRes = await athleteRepository.replaceEquipment(selectedEquipmentIds.toList());
    if (eqRes is Error<List<EquipmentItem>>) {
      _errorMessage = _extractMessage(eqRes.error);
      notifyListeners();
      return Result.error(eqRes.error);
    }

    final profRes = await athleteRepository.updateProfile(
      UserProfilePatch(
        trainingLocation: trainingLocation,
        onboardingStep: isEditing ? null : 4,
      ),
    );
    return _handleStepSave(profRes, nextStep: advance ? 4 : _currentStep);
  }

  Future<Result<bool>> _saveStep5({required bool advance}) async {
    final syncResult = await _syncInlineLimitations();
    if (syncResult is Error<void>) {
      _errorMessage = _extractMessage(syncResult.error);
      notifyListeners();
      return Result.error(syncResult.error);
    }

    final isFemale = biologicalSex == 'female';
    final res = await athleteRepository.updateProfile(
      UserProfilePatch(
        parqChestPain: parqChestPain,
        parqDizziness: parqDizziness,
        parqHeartCondition: parqHeartCondition,
        parqBoneJointIssue: parqBoneJointIssue,
        parqMedicalAdvice: parqMedicalAdvice,
        menstrualTrackingEnabled: isFemale ? menstrualTrackingEnabled : false,
        menstrualCycleLengthDays:
            isFemale && menstrualTrackingEnabled ? menstrualCycleLengthDays : null,
        menstrualCycleNotes: isFemale &&
                menstrualTrackingEnabled &&
                menstrualCycleNotes.trim().isNotEmpty
            ? menstrualCycleNotes.trim()
            : null,
        onboardingStep: isEditing ? null : 5,
      ),
    );
    return _handleStepSave(res, nextStep: advance ? 5 : _currentStep);
  }

  Future<Result<void>> _syncInlineLimitations() async {
    for (final entry in inlineLimitations.values) {
      if (entry.selected && entry.persistedId == null) {
        final created = await athleteRepository.createLimitation(
          injuryTagId: entry.tag.id,
          severity: entry.severity,
          currentPainLevel: entry.isActive ? entry.painLevel : 0,
          triggersNotes: entry.notes,
          isActive: entry.isActive,
        );
        if (created is Error<UserLimitation>) {
          return Result.error(created.error);
        }
        entry.persistedId = (created as Ok<UserLimitation>).value.id;
      } else if (entry.selected && entry.persistedId != null) {
        final updated = await athleteRepository.updateLimitation(
          entry.persistedId!,
          severity: entry.severity,
          currentPainLevel: entry.isActive ? entry.painLevel : 0,
          triggersNotes: entry.notes.trim().isEmpty ? null : entry.notes.trim(),
          isActive: entry.isActive,
        );
        if (updated is Error<UserLimitation>) {
          return Result.error(updated.error);
        }
      } else if (!entry.selected && entry.persistedId != null) {
        final removed = await athleteRepository.deleteLimitation(entry.persistedId!);
        if (removed is Error<void>) {
          return Result.error(removed.error);
        }
        entry.persistedId = null;
      }
    }
    return const Result.ok(null);
  }

  Future<Result<bool>> _finishOnboarding() async {
    if (!acceptTerms || !acceptAiData) {
      _errorMessage =
          'Acepta los términos de uso y el permiso de personalización para finalizar.';
      notifyListeners();
      return Result.error(Exception(_errorMessage));
    }

    final metricsToRecord = <({String type, double value, String unit})>[
      if (weeklyRunKm != null && weeklyRunKm! > 0)
        (type: 'weekly_run_km', value: weeklyRunKm!, unit: 'km'),
      if (best5kMinutes != null && best5kMinutes! > 0)
        (type: 'best_5k_seconds', value: best5kMinutes! * 60, unit: 'seconds'),
      if (restingHr != null && restingHr! > 0)
        (type: 'resting_hr', value: restingHr!.toDouble(), unit: 'bpm'),
      if (squatKg != null && squatKg! > 0)
        (type: 'squat_1rm_kg', value: squatKg!, unit: 'kg'),
      if (benchKg != null && benchKg! > 0)
        (type: 'bench_1rm_kg', value: benchKg!, unit: 'kg'),
      if (deadliftKg != null && deadliftKg! > 0)
        (type: 'deadlift_1rm_kg', value: deadliftKg!, unit: 'kg'),
    ];

    for (final metric in metricsToRecord) {
      final previous = _initialMetricValues[metric.type];
      if (previous != null && (previous - metric.value).abs() < 0.01) continue;
      final metricRes = await athleteRepository.createMetric(
        metricType: metric.type,
        value: metric.value,
        unit: metric.unit,
        source: isEditing ? 'manual' : 'onboarding',
      );
      if (metricRes is Error<AthleteMetric>) {
        _errorMessage = _extractMessage(metricRes.error);
        notifyListeners();
        return Result.error(metricRes.error);
      }
      _initialMetricValues[metric.type] = metric.value;
    }

    final profileRes = await athleteRepository.updateProfile(
      UserProfilePatch(
        notesForAi: notesForAi.trim().isEmpty ? null : notesForAi.trim(),
        acceptTerms: acceptTerms,
        acceptAiData: acceptAiData,
        onboardingStep: isEditing ? null : totalSteps,
        onboardingCompleted: true,
      ),
    );
    if (profileRes is Error<UserProfile>) {
      _errorMessage = _extractMessage(profileRes.error);
      notifyListeners();
      return Result.error(profileRes.error);
    }

    if (!isEditing) {
      // Generación automática inicial no bloqueante tras completar onboarding.
      await athleteRepository.generatePlan(forceRegenerate: true);
    }

    await draftStorage.clearDraft(_draftUserId);
    await authRepository.refreshSession();
    return const Result.ok(true);
  }

  Result<bool> _handleStepSave(Result<UserProfile> res, {required int nextStep}) {
    switch (res) {
      case Ok():
        _currentStep = nextStep;
        _persistLocalDraft();
        notifyListeners();
        return const Result.ok(false);
      case Error(:final error):
        _errorMessage = _extractMessage(error);
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _addRaceEvent(
    ({String distance, String priority, String? name, DateTime? date}) input,
  ) async {
    clearError();
    final res = await athleteRepository.createRaceEvent(
      distance: input.distance,
      priority: input.priority,
      eventName: input.name,
      eventDate: input.date,
    );
    switch (res) {
      case Ok(:final value):
        final listRes = await athleteRepository.loadRaceEvents();
        if (listRes is Ok<List<RaceEvent>>) {
          raceEvents = listRes.value;
        } else {
          raceEvents = [...raceEvents, value];
        }
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = _extractMessage(error);
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _removeRaceEvent(String raceId) async {
    clearError();
    final res = await athleteRepository.deleteRaceEvent(raceId);
    switch (res) {
      case Ok():
        raceEvents = raceEvents.where((e) => e.id != raceId).toList();
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        _errorMessage = _extractMessage(error);
        notifyListeners();
        return Result.error(error);
    }
  }

  String _extractMessage(Exception error) {
    return error is ApiException
        ? error.message
        : 'No se pudo guardar este paso. Intenta nuevamente.';
  }

  @override
  void dispose() {
    _draftDebounce?.cancel();
    loadWorkspace.dispose();
    saveAndNext.dispose();
    saveAndExitEdit.dispose();
    addRaceEvent.dispose();
    removeRaceEvent.dispose();
    super.dispose();
  }
}
