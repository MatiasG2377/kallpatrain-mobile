import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../domain/models/coach.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/inline_error_banner.dart';

/// Centro de Coach IA: Resumen semanal (`weekly_reviewer`) + Chat contextual (`coach_chat`).
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  static const List<String> _quickPrompts = [
    '¿Qué hago si me molesta la rodilla?',
    '¿Cómo cambio un ejercicio hoy?',
    '¿Cómo voy esta semana?',
  ];

  final TextEditingController _inputController = TextEditingController();
  final List<({bool isUser, String text, String? safetyNote})> _messages = [];

  WeeklyReview? _review;
  bool _loadingReview = true;
  bool _sending = false;
  String? _reviewError;

  @override
  void initState() {
    super.initState();
    _loadWeeklyReview();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _loadWeeklyReview() async {
    setState(() {
      _loadingReview = true;
      _reviewError = null;
    });
    final res = await context.read<AthleteRepository>().getWeeklyReview();
    if (!mounted) return;
    switch (res) {
      case Ok(:final value):
        setState(() {
          _review = value;
          _loadingReview = false;
        });
      case Error():
        setState(() {
          _loadingReview = false;
          _reviewError = 'No pudimos cargar tu resumen semanal IA.';
        });
    }
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _sending) return;
    if (preset == null) _inputController.clear();

    setState(() {
      _messages.add((isUser: true, text: text, safetyNote: null));
      _sending = true;
    });

    final res = await context.read<AthleteRepository>().chatWithCoach(text);
    if (!mounted) return;
    switch (res) {
      case Ok(:final value):
        setState(() {
          _messages.add((
            isUser: false,
            text: value.reply,
            safetyNote: value.safetyNote,
          ));
          _sending = false;
        });
      case Error():
        setState(() {
          _messages.add((
            isUser: false,
            text: 'No pude conectar con el Coach IA ahora mismo. Intenta nuevamente.',
            safetyNote: null,
          ));
          _sending = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        title: const Text('Coach IA'),
        actions: [
          IconButton(
            tooltip: 'Actualizar resumen semanal',
            onPressed: _loadingReview ? null : _loadWeeklyReview,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  // Resumen Semanal IA (weekly_reviewer)
                  if (_loadingReview)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.cardLow,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Analizando tu semana...'),
                        ],
                      ),
                    )
                  else if (_reviewError != null)
                    InlineErrorBanner(message: _reviewError!)
                  else if (_review != null)
                    _WeeklyReviewCard(review: _review!),

                  const SizedBox(height: 16),
                  Text('Pregúntale a tu Coach', style: textTheme.titleMedium),
                  const SizedBox(height: 8),

                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickPrompts.map((prompt) {
                      return ActionChip(
                        label: Text(prompt, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        onPressed: _sending ? null : () => _sendMessage(prompt),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  if (_messages.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'Tu Coach conoce tu plan, tus molestias activas y tu Mapa Muscular. Escribe cualquier duda sobre ejercicios, carga o molestias.',
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                      ),
                    ),

                  ..._messages.map((msg) {
                    final align =
                        msg.isUser ? Alignment.centerRight : Alignment.centerLeft;
                    return Align(
                      alignment: align,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 420),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : AppColors.cardLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: msg.isUser
                                ? AppColors.primary.withValues(alpha: 0.5)
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(msg.text, style: textTheme.bodyMedium),
                            if (msg.safetyNote != null &&
                                msg.safetyNote!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Guardrail: ${msg.safetyNote}',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  color: AppColors.warning,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),

                  if (_sending)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text('Coach escribiendo...'),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'Escribe tu pregunta al Coach IA...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Enviar',
                      onPressed: _sending ? null : () => _sendMessage(),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyReviewCard extends StatelessWidget {
  const _WeeklyReviewCard({required this.review});

  final WeeklyReview review;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardHigh,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: AppColors.primaryText, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Resumen semanal IA',
                  style: textTheme.titleSmall?.copyWith(color: AppColors.primaryText),
                ),
              ),
              Text(
                '${review.completedSessions}/${review.totalSessions}',
                style: textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(review.summary, style: textTheme.bodyMedium),
          if (review.highlights.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...review.highlights.map(
              (h) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(color: AppColors.success)),
                    Expanded(
                      child: Text(
                        h,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (review.recommendations.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...review.recommendations.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('→ ', style: TextStyle(color: AppColors.primaryText)),
                    Expanded(
                      child: Text(
                        r,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
