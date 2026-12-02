/// Modelos de check-in diario y decisión de readiness (veto de la IA).
class AthleteCheckin {
  const AthleteCheckin({
    required this.id,
    required this.painNow,
    required this.recordedAt,
    this.pain24h,
    this.sleepHours,
    this.fatigue,
    this.note,
    this.injuryTagId,
    this.sessionId,
  });

  final String id;
  final int painNow;
  final int? pain24h;
  final double? sleepHours;
  final int? fatigue;
  final String? note;
  final int? injuryTagId;
  final String? sessionId;
  final DateTime recordedAt;

  factory AthleteCheckin.fromJson(Map<String, dynamic> json) {
    return AthleteCheckin(
      id: json['id'] as String,
      painNow: (json['pain_now'] as num?)?.toInt() ?? 0,
      pain24h: (json['pain_24h'] as num?)?.toInt(),
      sleepHours: (json['sleep_hours'] as num?)?.toDouble(),
      fatigue: (json['fatigue'] as num?)?.toInt(),
      note: json['note'] as String?,
      injuryTagId: (json['injury_tag_id'] as num?)?.toInt(),
      sessionId: json['session_id'] as String?,
      recordedAt: DateTime.tryParse(json['recorded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Decisión estructurada: go, go_reduced, hold_running, hold_all o seek_medical.
class ReadinessDecisionInfo {
  const ReadinessDecisionInfo({
    required this.decision,
    required this.reason,
    this.recheckAfterHours,
    this.isActive = true,
    this.createdAt,
  });

  final String decision;
  final String reason;
  final int? recheckAfterHours;
  final bool isActive;
  final DateTime? createdAt;

  bool get blocksAll => decision == 'hold_all' || decision == 'seek_medical';
  bool get blocksRunning => decision == 'hold_running' || blocksAll;
  bool get reducesLoad => decision == 'go_reduced';

  factory ReadinessDecisionInfo.fromJson(Map<String, dynamic> json) {
    return ReadinessDecisionInfo(
      decision: json['decision'] as String? ?? 'go',
      reason: json['reason'] as String? ?? '',
      recheckAfterHours: (json['recheck_after_hours'] as num?)?.toInt(),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}

class ReadinessToday {
  const ReadinessToday({
    this.checkin,
    this.decision,
    this.nextSessionId,
    this.nextSessionTitle,
    this.nextSessionWeekday,
  });

  final AthleteCheckin? checkin;
  final ReadinessDecisionInfo? decision;
  final String? nextSessionId;
  final String? nextSessionTitle;
  final String? nextSessionWeekday;

  factory ReadinessToday.fromJson(Map<String, dynamic> json) {
    return ReadinessToday(
      checkin: json['checkin'] != null
          ? AthleteCheckin.fromJson(json['checkin'] as Map<String, dynamic>)
          : null,
      decision: json['decision'] != null
          ? ReadinessDecisionInfo.fromJson(
              json['decision'] as Map<String, dynamic>,
            )
          : null,
      nextSessionId: json['next_session_id'] as String?,
      nextSessionTitle: json['next_session_title'] as String?,
      nextSessionWeekday: json['next_session_weekday'] as String?,
    );
  }
}

class CheckinResult {
  const CheckinResult({
    required this.checkin,
    this.decision,
    this.affectedSessionIds = const [],
    this.blockedSessionIds = const [],
  });

  final AthleteCheckin checkin;
  final ReadinessDecisionInfo? decision;
  final List<String> affectedSessionIds;
  final List<String> blockedSessionIds;

  factory CheckinResult.fromJson(Map<String, dynamic> json) {
    return CheckinResult(
      checkin: AthleteCheckin.fromJson(json['checkin'] as Map<String, dynamic>),
      decision: json['decision'] != null
          ? ReadinessDecisionInfo.fromJson(
              json['decision'] as Map<String, dynamic>,
            )
          : null,
      affectedSessionIds: (json['affected_session_ids'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      blockedSessionIds: (json['blocked_session_ids'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
    );
  }
}

class SessionReadinessResult {
  const SessionReadinessResult({
    required this.sessionId,
    required this.decision,
    required this.reason,
    required this.blocked,
    this.recheckAfterHours,
  });

  final String sessionId;
  final String decision;
  final String reason;
  final bool blocked;
  final int? recheckAfterHours;

  factory SessionReadinessResult.fromJson(Map<String, dynamic> json) {
    return SessionReadinessResult(
      sessionId: json['session_id'] as String? ?? '',
      decision: json['decision'] as String? ?? 'go',
      reason: json['reason'] as String? ?? '',
      blocked: json['blocked'] as bool? ?? false,
      recheckAfterHours: (json['recheck_after_hours'] as num?)?.toInt(),
    );
  }
}
