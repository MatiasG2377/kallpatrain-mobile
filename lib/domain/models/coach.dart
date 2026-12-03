/// Respuesta del agente conversacional `coach_chat`.
class CoachChatReply {
  const CoachChatReply({
    required this.reply,
    required this.agentKey,
    required this.generationMode,
    this.safetyNote,
  });

  final String reply;
  final String agentKey;
  final String generationMode;
  final String? safetyNote;

  factory CoachChatReply.fromJson(Map<String, dynamic> json) {
    return CoachChatReply(
      reply: json['reply'] as String? ?? '',
      agentKey: json['agent_key'] as String? ?? 'coach_chat',
      generationMode: json['generation_mode'] as String? ?? 'fallback',
      safetyNote: json['safety_note'] as String?,
    );
  }
}

/// Resumen semanal generado por `weekly_reviewer`.
class WeeklyReview {
  const WeeklyReview({
    required this.summary,
    required this.highlights,
    required this.recommendations,
    required this.completedSessions,
    required this.totalSessions,
    required this.agentKey,
    required this.generationMode,
  });

  final String summary;
  final List<String> highlights;
  final List<String> recommendations;
  final int completedSessions;
  final int totalSessions;
  final String agentKey;
  final String generationMode;

  factory WeeklyReview.fromJson(Map<String, dynamic> json) {
    return WeeklyReview(
      summary: json['summary'] as String? ?? '',
      highlights: (json['highlights'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      completedSessions: (json['completed_sessions'] as num?)?.toInt() ?? 0,
      totalSessions: (json['total_sessions'] as num?)?.toInt() ?? 0,
      agentKey: json['agent_key'] as String? ?? 'weekly_reviewer',
      generationMode: json['generation_mode'] as String? ?? 'fallback',
    );
  }
}
