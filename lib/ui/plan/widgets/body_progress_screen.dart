import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/athlete_repository.dart';
import '../../../domain/models/training_plan.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/inline_error_banner.dart';

/// Mapa corporal gamificado con porcentaje de fuerza/estímulo por grupo muscular.
class BodyProgressScreen extends StatefulWidget {
  const BodyProgressScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<BodyProgressScreen> createState() => _BodyProgressScreenState();
}

class _BodyProgressScreenState extends State<BodyProgressScreen> {
  BodyProgressSummary? _summary;
  bool _loading = true;
  String? _error;
  String? _selectedZoneKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await context.read<AthleteRepository>().getBodyProgress();
    if (!mounted) return;
    switch (res) {
      case Ok(:final value):
        setState(() {
          _summary = value;
          _selectedZoneKey ??=
              value.zones.isNotEmpty ? value.zones.first.zoneKey : null;
          _loading = false;
        });
      case Error():
        setState(() {
          _error = 'No pudimos cargar tu mapa muscular.';
          _loading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final summary = _summary;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        backgroundColor: AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        title: const Text('Mapa Muscular'),
        actions: [
          if (widget.embedded)
            IconButton(
              tooltip: 'Actualizar',
              onPressed: _load,
              icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.sm,
              AppSpacing.pageHorizontal,
              AppSpacing.xxl,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _loading && summary == null
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 64),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : summary == null
                          ? InlineErrorBanner(
                              message: _error ?? 'Sin datos de progreso todavía.',
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_error != null) ...[
                                  InlineErrorBanner(message: _error!),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                _LevelBannerCard(summary: summary),
                                const SizedBox(height: AppSpacing.lg),
                                _BodySilhouetteCard(
                                  summary: summary,
                                  selectedZoneKey: _selectedZoneKey,
                                  onSelectZone: (key) => setState(() {
                                    _selectedZoneKey = key;
                                  }),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  'Progreso por grupo muscular',
                                  style: textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Avance gradual (~3–4% por sesión). Si una zona supera ${summary.decayGraceDays} días sin estímulo, su % desciende progresivamente.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                ...summary.zones.map(
                                  (zone) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: _MuscleZoneTile(
                                      zone: zone,
                                      isSelected:
                                          _selectedZoneKey == zone.zoneKey,
                                      onTap: () => setState(() {
                                        _selectedZoneKey = zone.zoneKey;
                                      }),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _zoneColor(double pct) {
  if (pct <= 0.1) return AppColors.cardHigh;
  if (pct < 25) return AppColors.warning;
  if (pct < 60) return AppColors.primary;
  return AppColors.success;
}

class _LevelBannerCard extends StatelessWidget {
  const _LevelBannerCard({required this.summary});

  final BodyProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardHigh,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary),
            ),
            child: Center(
              child: Text(
                '${summary.overallScorePct.round()}%',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.primaryText,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.levelLabel, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${summary.totalCompletedSessions} sesiones completadas · Balance corporal global',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BodySilhouetteCard extends StatelessWidget {
  const _BodySilhouetteCard({
    required this.summary,
    required this.selectedZoneKey,
    required this.onSelectZone,
  });

  final BodyProgressSummary summary;
  final String? selectedZoneKey;
  final ValueChanged<String> onSelectZone;

  @override
  Widget build(BuildContext context) {
    final byKey = {for (final z in summary.zones) z.zoneKey: z};
    double pct(String key) => byKey[key]?.scorePct ?? 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 280,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(150, 260),
              painter: _BodySilhouettePainter(
                chestPct: pct('chest'),
                shouldersPct: pct('shoulders'),
                armsPct: pct('arms'),
                backPct: pct('back'),
                corePct: pct('core'),
                glutesPct: pct('glutes'),
                legsPct: pct('legs'),
              ),
            ),
            // Etiquetas porcentuales señalando cada región corporal
            Positioned(
              top: 38,
              left: 6,
              child: _BodyCalloutBadge(
                label: 'Hombros',
                zone: byKey['shoulders'],
                selected: selectedZoneKey == 'shoulders',
                onTap: () => onSelectZone('shoulders'),
              ),
            ),
            Positioned(
              top: 38,
              right: 6,
              child: _BodyCalloutBadge(
                label: 'Pecho',
                zone: byKey['chest'],
                selected: selectedZoneKey == 'chest',
                onTap: () => onSelectZone('chest'),
              ),
            ),
            Positioned(
              top: 96,
              left: 6,
              child: _BodyCalloutBadge(
                label: 'Brazos',
                zone: byKey['arms'],
                selected: selectedZoneKey == 'arms',
                onTap: () => onSelectZone('arms'),
              ),
            ),
            Positioned(
              top: 96,
              right: 6,
              child: _BodyCalloutBadge(
                label: 'Espalda',
                zone: byKey['back'],
                selected: selectedZoneKey == 'back',
                onTap: () => onSelectZone('back'),
              ),
            ),
            Positioned(
              top: 154,
              left: 6,
              child: _BodyCalloutBadge(
                label: 'Core',
                zone: byKey['core'],
                selected: selectedZoneKey == 'core',
                onTap: () => onSelectZone('core'),
              ),
            ),
            Positioned(
              top: 154,
              right: 6,
              child: _BodyCalloutBadge(
                label: 'Glúteos',
                zone: byKey['glutes'],
                selected: selectedZoneKey == 'glutes',
                onTap: () => onSelectZone('glutes'),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 6,
              child: _BodyCalloutBadge(
                label: 'Piernas',
                zone: byKey['legs'],
                selected: selectedZoneKey == 'legs',
                onTap: () => onSelectZone('legs'),
              ),
            ),
            Positioned(
              bottom: 12,
              right: 6,
              child: _BodyCalloutBadge(
                label: 'Cardio',
                zone: byKey['cardio'],
                selected: selectedZoneKey == 'cardio',
                onTap: () => onSelectZone('cardio'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyCalloutBadge extends StatelessWidget {
  const _BodyCalloutBadge({
    required this.label,
    required this.zone,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final BodyMuscleZone? zone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = zone?.scorePct ?? 0.0;
    final color = _zoneColor(pct);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : color,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              '$label ${pct.round()}%',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodySilhouettePainter extends CustomPainter {
  const _BodySilhouettePainter({
    required this.chestPct,
    required this.shouldersPct,
    required this.armsPct,
    required this.backPct,
    required this.corePct,
    required this.glutesPct,
    required this.legsPct,
  });

  final double chestPct;
  final double shouldersPct;
  final double armsPct;
  final double backPct;
  final double corePct;
  final double glutesPct;
  final double legsPct;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final stroke = Paint()
      ..color = AppColors.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    void drawZone(RRect rect, double pct) {
      final fill = Paint()
        ..color = pct <= 0.1
            ? AppColors.surface
            : _zoneColor(pct).withValues(alpha: 0.78);
      canvas.drawRRect(rect, fill);
      canvas.drawRRect(rect, stroke);
    }

    // Cabeza
    canvas.drawCircle(
      Offset(cx, 20),
      14,
      Paint()..color = AppColors.cardHigh,
    );
    canvas.drawCircle(Offset(cx, 20), 14, stroke);

    // Hombros
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx - 28, 52), width: 18, height: 18),
        const Radius.circular(8),
      ),
      shouldersPct,
    );
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + 28, 52), width: 18, height: 18),
        const Radius.circular(8),
      ),
      shouldersPct,
    );

    // Pecho (con leve tinte combinado de espalda en el borde)
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 62), width: 44, height: 28),
        const Radius.circular(8),
      ),
      chestPct > 0 ? chestPct : backPct * 0.6,
    );

    // Brazos
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx - 34, 96), width: 14, height: 54),
        const Radius.circular(7),
      ),
      armsPct,
    );
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + 34, 96), width: 14, height: 54),
        const Radius.circular(7),
      ),
      armsPct,
    );

    // Core
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 100), width: 38, height: 36),
        const Radius.circular(6),
      ),
      corePct,
    );

    // Glúteos / Cadera
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 134), width: 42, height: 22),
        const Radius.circular(8),
      ),
      glutesPct,
    );

    // Piernas
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx - 12, 198), width: 18, height: 92),
        const Radius.circular(9),
      ),
      legsPct,
    );
    drawZone(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + 12, 198), width: 18, height: 92),
        const Radius.circular(9),
      ),
      legsPct,
    );
  }

  @override
  bool shouldRepaint(covariant _BodySilhouettePainter oldDelegate) {
    return chestPct != oldDelegate.chestPct ||
        shouldersPct != oldDelegate.shouldersPct ||
        armsPct != oldDelegate.armsPct ||
        backPct != oldDelegate.backPct ||
        corePct != oldDelegate.corePct ||
        glutesPct != oldDelegate.glutesPct ||
        legsPct != oldDelegate.legsPct;
  }
}

class _MuscleZoneTile extends StatelessWidget {
  const _MuscleZoneTile({
    required this.zone,
    required this.isSelected,
    required this.onTap,
  });

  final BodyMuscleZone zone;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = _zoneColor(zone.scorePct);
    final trendLabel = switch (zone.trend) {
      'growing' => 'En alza',
      'decaying' => 'Bajando por descanso',
      'active' => 'Activo',
      _ => 'Sin entrenar',
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardLow,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(zone.label, style: textTheme.titleSmall),
                ),
                Text(
                  trendLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: zone.trend == 'decaying'
                        ? AppColors.warning
                        : zone.scorePct > 0
                            ? AppColors.textSecondary
                            : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${zone.scorePct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: zone.scorePct > 0 ? color : AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (zone.scorePct / 100).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: AppColors.surface,
                valueColor: AlwaysStoppedAnimation<Color>(
                  zone.scorePct > 0 ? color : AppColors.borderStrong,
                ),
              ),
            ),
            if (zone.sessionsCount > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${zone.sessionsCount} sesiones · ${zone.totalEffectiveSets} series efectivas${zone.daysSinceTrained != null ? ' · hace ${zone.daysSinceTrained} d' : ''}',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
