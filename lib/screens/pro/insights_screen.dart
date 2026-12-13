import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../ml/bkt_mastery.dart';
import '../../ml/question_attempt.dart';
import '../../services/attempt_sync_service.dart';
import '../../services/mastery_service.dart';
import '../../services/network_service.dart';
import '../../services/pro_service.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import 'pro_paywall_screen.dart';
import 'pro_widgets.dart';

/// Pure computed analytics snapshot for [InsightsScreen].
class InsightsSnapshot {
  final int? readinessPercent;
  final int subjectCount;
  final List<double?> weeklyAccuracies;
  final List<TopicMastery> focusTopics;
  final List<double> dailyStudyMinutes;
  final int totalWeekMinutes;

  const InsightsSnapshot({
    required this.readinessPercent,
    required this.subjectCount,
    required this.weeklyAccuracies,
    required this.focusTopics,
    required this.dailyStudyMinutes,
    required this.totalWeekMinutes,
  });

  bool get hasWeeklyTrend => weeklyAccuracies.any((v) => v != null);

  bool get hasStudyTime => totalWeekMinutes > 0 || dailyStudyMinutes.any((m) => m > 0);

  String get formattedStudyTime {
    final hours = totalWeekMinutes ~/ 60;
    final mins = totalWeekMinutes % 60;
    return '${hours}h ${mins}m this week';
  }

  /// Computes read-only metrics from persisted [masteries] and [attempts].
  ///
  /// - Readiness: integer-rounded mean of [TopicMastery.mastery] * 100 across
  ///   all topics with stored mastery data (`null` when [masteries] is empty).
  /// - Trend: weekly accuracy (correct / total) across the last 4 calendar weeks
  ///   (Mon–Sun); weeks with 0 attempts stay `null` (gap, never fabricated).
  /// - Focus topics: up to 3 weakest topics sorted ascending by mastery.
  /// - Study time: summed `timeTakenMs` per weekday (Mon–Sun) in the current week.
  static InsightsSnapshot compute({
    required Map<String, TopicMastery> masteries,
    required List<QuestionAttempt> attempts,
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toLocal();
    final today = DateTime(reference.year, reference.month, reference.day);
    final currentWeekMonday = today.subtract(Duration(days: today.weekday - 1));

    int? readiness;
    var subjectCount = 0;
    var focus = <TopicMastery>[];

    if (masteries.isNotEmpty) {
      final values = masteries.values.toList();
      final totalMastery = values.fold<double>(0.0, (sum, m) => sum + m.mastery);
      readiness = ((totalMastery / values.length) * 100).round().clamp(0, 100);

      final subjects = values
          .map((m) => m.subject.trim().toLowerCase())
          .where((s) => s.isNotEmpty)
          .toSet();
      subjectCount = subjects.length;

      values.sort((a, b) {
        final cmp = a.mastery.compareTo(b.mastery);
        if (cmp != 0) return cmp;
        final subjCmp = a.subject.compareTo(b.subject);
        if (subjCmp != 0) return subjCmp;
        return a.topic.compareTo(b.topic);
      });
      focus = values.take(3).toList();
    }

    // Weekly accuracy for the 4 calendar weeks ending at the current week.
    final weeklyAccuracies = List<double?>.filled(4, null);
    for (var i = 0; i < 4; i++) {
      final weekStart = currentWeekMonday.subtract(Duration(days: (3 - i) * 7));
      final weekEnd = weekStart.add(const Duration(days: 7));
      var correct = 0;
      var total = 0;
      for (final a in attempts) {
        final local = a.answeredAt.toLocal();
        if (!local.isBefore(weekStart) && local.isBefore(weekEnd)) {
          total++;
          if (a.correct) correct++;
        }
      }
      if (total > 0) {
        weeklyAccuracies[i] = correct / total;
      }
    }

    // Study time for the current Mon–Sun week.
    final dailyMs = List<int>.filled(7, 0);
    final currentWeekEnd = currentWeekMonday.add(const Duration(days: 7));
    var totalWeekMs = 0;
    for (final a in attempts) {
      final local = a.answeredAt.toLocal();
      if (!local.isBefore(currentWeekMonday) && local.isBefore(currentWeekEnd)) {
        final dayIdx = local.weekday - 1;
        if (dayIdx >= 0 && dayIdx < 7) {
          final safeMs = a.timeTakenMs < 0 ? 0 : a.timeTakenMs;
          dailyMs[dayIdx] += safeMs;
          totalWeekMs += safeMs;
        }
      }
    }

    final dailyMinutes = dailyMs.map((ms) => ms / 60000.0).toList();
    final totalWeekMinutes = (totalWeekMs / 60000.0).round();

    return InsightsSnapshot(
      readinessPercent: readiness,
      subjectCount: subjectCount,
      weeklyAccuracies: weeklyAccuracies,
      focusTopics: focus,
      dailyStudyMinutes: dailyMinutes,
      totalWeekMinutes: totalWeekMinutes,
    );
  }
}

class InsightsScreen extends StatefulWidget {
  final DateTime Function()? nowProvider;

  const InsightsScreen({super.key, this.nowProvider});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  bool _isLoading = true;
  ProEntitlement? _entitlement;
  InsightsSnapshot _snapshot = const InsightsSnapshot(
    readinessPercent: null,
    subjectCount: 0,
    weeklyAccuracies: [null, null, null, null],
    focusTopics: [],
    dailyStudyMinutes: [0, 0, 0, 0, 0, 0, 0],
    totalWeekMinutes: 0,
  );

  @override
  void initState() {
    super.initState();
    ProService.entitlementNotifier.addListener(_onEntitlementChanged);
    _loadData();
  }

  @override
  void dispose() {
    ProService.entitlementNotifier.removeListener(_onEntitlementChanged);
    super.dispose();
  }

  void _onEntitlementChanged() {
    if (!mounted) return;
    setState(() {
      _entitlement = ProService.entitlementNotifier.value;
    });
  }

  Future<void> _loadData() async {
    final now = widget.nowProvider?.call();
    final entitlement = await ProService.loadEntitlement(now: now);
    final user = SupabaseService.instance.currentUser;
    final masteries = await MasteryService.loadOrRebuildMasteries();

    var attempts = await AttemptSyncService.logger.getAttempts(userId: user?.id);
    if (attempts.isEmpty &&
        user != null &&
        SupabaseService.instance.isInitialized &&
        await NetworkService.isOnline()) {
      try {
        final rows = await SupabaseService.instance.client
            .from('question_attempts')
            .select()
            .eq('user_id', user.id)
            .order('answered_at', ascending: true);
        attempts = (rows as List)
            .map((r) => QuestionAttempt.fromJson(Map<String, dynamic>.from(r as Map)))
            .toList();
      } catch (_) {}
    }

    // Normalize masteries into a TopicMastery map keyed consistently.
    final computedSnapshot = InsightsSnapshot.compute(
      masteries: masteries,
      attempts: attempts,
      now: now,
    );

    if (!mounted) return;
    setState(() {
      _entitlement = entitlement;
      _snapshot = computedSnapshot;
      _isLoading = false;
    });
  }

  Future<void> _openPaywall() async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProPaywallScreen()),
    );
    await _loadData();
  }

  Widget _buildLockedView(BuildContext context) {
    final c = context.colors;

    return StudyPageBody(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageGutter,
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Ghost placeholder cards (structural silhouettes only, no fabricated data)
              ExcludeSemantics(
                child: Column(
                  children: [
                    _GhostPlaceholderCard(height: 152, color: c.surface, blockColor: c.surfaceMuted, borderColor: c.border),
                    const SizedBox(height: 12),
                    _GhostPlaceholderCard(height: 170, color: c.surface, blockColor: c.surfaceMuted, borderColor: c.border),
                    const SizedBox(height: 12),
                    _GhostPlaceholderCard(height: 140, color: c.surface, blockColor: c.surfaceMuted, borderColor: c.border),
                  ],
                ),
              ),
              // Centered lock overlay card
              Container(
                key: const Key('insights_lock_card'),
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(
                    color: c.border,
                    width: AppBorders.hairline,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.navy,
                        shape: BoxShape.circle,
                      ),
                      child: const ExcludeSemantics(
                        child: Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.textLight,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Insights is a Pro feature',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'See mastery trends, predicted readiness, and the topics that need your focus.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        height: 1.45,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ProPrimaryButton(
                      buttonKey: const Key('insights_unlock_button'),
                      label: 'Unlock with Pro',
                      onPressed: _openPaywall,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: AppSizes.touchTargetAndroid,
                      child: TextButton(
                        key: const Key('insights_maybe_later_button'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Maybe later',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Your mastery and recommendations stay free in Quizzes.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProView(BuildContext context) {
    final c = context.colors;

    return StudyPageBody(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageGutter,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Readiness Card
          _buildReadinessCard(context, c),
          const SizedBox(height: 14),

          // 2. Mastery Trend Card (Last 4 weeks)
          _buildMasteryTrendCard(context, c),
          const SizedBox(height: 14),

          // 3. Focus Topics Card (3 weakest topics)
          _buildFocusTopicsCard(context, c),
          const SizedBox(height: 14),

          // 4. Study Time Card (Mon-Sun current week)
          _buildStudyTimeCard(context, c),
        ],
      ),
    );
  }

  Widget _buildReadinessCard(BuildContext context, StudyNestColors c) {
    final readiness = _snapshot.readinessPercent;
    final subjectCount = _snapshot.subjectCount;

    return StudyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Predicted readiness',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          if (readiness == null)
            Text(
              'Take a quiz and your readiness will appear here.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.45,
                color: c.textSecondary,
              ),
            )
          else
            Row(
              children: [
                SizedBox(
                  key: const Key('insights_readiness_donut'),
                  width: 88,
                  height: 88,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ExcludeSemantics(
                        child: CustomPaint(
                          size: const Size(88, 88),
                          painter: _ReadinessDonutPainter(
                            fraction: readiness / 100.0,
                            trackColor: c.surfaceMuted,
                            arcColor:
                                readiness >= 60 ? c.emeraldUi : AppColors.amber,
                          ),
                        ),
                      ),
                      Text(
                        '$readiness%',
                        style: AppTextStyles.tabular(
                          TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        readiness >= 75
                            ? 'On track'
                            : (readiness >= 50 ? 'Building momentum' : 'Early focus'),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Based on mastery across $subjectCount ${subjectCount == 1 ? 'subject' : 'subjects'}',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildMasteryTrendCard(BuildContext context, StudyNestColors c) {
    return StudyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mastery trend',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              Text(
                'Last 4 weeks',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!_snapshot.hasWeeklyTrend)
            Text(
              'Complete quizzes over time to see your weekly accuracy trend.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.45,
                color: c.textSecondary,
              ),
            )
          else ...[
            SizedBox(
              key: const Key('insights_trend_chart'),
              width: double.infinity,
              height: 112,
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _WeeklyTrendPainter(
                    values: _snapshot.weeklyAccuracies,
                    gridColor: c.border,
                    lineColor: c.amberDark,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(4, (i) {
                final val = _snapshot.weeklyAccuracies[i];
                final pct = val == null ? '—' : '${(val * 100).round()}%';
                return Text(
                  'Week ${i + 1}\n$pct',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFocusTopicsCard(BuildContext context, StudyNestColors c) {
    final focus = _snapshot.focusTopics;

    return StudyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Focus topics',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          if (focus.isEmpty)
            Text(
              'Take a quiz to uncover the topics that need your focus.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.45,
                color: c.textSecondary,
              ),
            )
          else
            Column(
              children: List.generate(focus.length, (idx) {
                final m = focus[idx];
                final pct = (m.mastery * 100).round().clamp(0, 100);
                final isStrong = pct >= 60;
                return Padding(
                  padding: EdgeInsets.only(bottom: idx == focus.length - 1 ? 0 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.topic,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: c.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  m.subject,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '$pct%',
                            style: AppTextStyles.tabular(
                              TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isStrong ? c.emeraldText : c.amberDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      StudyLinearProgress(
                        value: m.mastery,
                        fillColor: isStrong ? c.emeraldUi : AppColors.amber,
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildStudyTimeCard(BuildContext context, StudyNestColors c) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final mins = _snapshot.dailyStudyMinutes;

    return StudyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Study time',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
              Text(
                _snapshot.formattedStudyTime,
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!_snapshot.hasStudyTime)
            Text(
              'Quiz time this week will appear here once you answer a few questions.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.45,
                color: c.textSecondary,
              ),
            )
          else ...[
            SizedBox(
              key: const Key('insights_study_time_bars'),
              width: double.infinity,
              height: 92,
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _WeeklyBarsPainter(
                    minutes: mins,
                    barColor: context.isDark ? AppColors.amber : AppColors.navy,
                    emptyBarColor: c.surfaceMuted,
                    baselineColor: c.border,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                return Expanded(
                  child: Text(
                    weekdays[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isPro =
        _entitlement?.isActiveAt(widget.nowProvider?.call()) ?? false;

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      appBar: AppBar(
        leading: Semantics(
          button: true,
          label: 'Back',
          excludeSemantics: true,
          child: IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: c.textPrimary),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context);
            },
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Insights',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
            if (isPro) ...[
              const SizedBox(width: 8),
              const ProPillBadge(),
            ],
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(color: c.amberDark),
              )
            : FocusTraversalGroup(
                child: isPro ? _buildProView(context) : _buildLockedView(context),
              ),
      ),
    );
  }
}

class _GhostPlaceholderCard extends StatelessWidget {
  final double height;
  final Color color;
  final Color blockColor;
  final Color borderColor;

  const _GhostPlaceholderCard({
    required this.height,
    required this.color,
    required this.blockColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: borderColor, width: AppBorders.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 110,
            height: 14,
            decoration: BoxDecoration(
              color: blockColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: blockColor,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadinessDonutPainter extends CustomPainter {
  final double fraction;
  final Color trackColor;
  final Color arcColor;

  const _ReadinessDonutPainter({
    required this.fraction,
    required this.trackColor,
    required this.arcColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 9.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final arcPaint = Paint()
      ..color = arcColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * fraction.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ReadinessDonutPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.arcColor != arcColor;
}

class _WeeklyTrendPainter extends CustomPainter {
  final List<double?> values;
  final Color gridColor;
  final Color lineColor;

  const _WeeklyTrendPainter({
    required this.values,
    required this.gridColor,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    for (final factor in [0.0, 0.5, 1.0]) {
      final y = size.height - 10 - (size.height - 20) * factor;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = <Offset?>[];
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) {
        points.add(null);
      } else {
        final x = values.length == 1
            ? size.width / 2
            : 18 + (size.width - 36) * (i / (values.length - 1));
        final y = size.height - 10 - (size.height - 20) * v.clamp(0.0, 1.0);
        points.add(Offset(x, y));
      }
    }

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      if (a != null && b != null) {
        canvas.drawLine(a, b, linePaint);
      }
    }

    for (final p in points) {
      if (p != null) {
        canvas.drawCircle(p, 4.5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyTrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.lineColor != lineColor;
}

class _WeeklyBarsPainter extends CustomPainter {
  final List<double> minutes;
  final Color barColor;
  final Color emptyBarColor;
  final Color baselineColor;

  const _WeeklyBarsPainter({
    required this.minutes,
    required this.barColor,
    required this.emptyBarColor,
    required this.baselineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maxMin = minutes.fold<double>(0.0, (a, b) => math.max(a, b));
    final safeMax = maxMin <= 0 ? 1.0 : maxMin;

    final baselinePaint = Paint()
      ..color = baselineColor
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      baselinePaint,
    );

    final slotWidth = size.width / 7;
    final barWidth = math.min(24.0, slotWidth * 0.52);

    for (var i = 0; i < 7; i++) {
      final val = minutes[i];
      final barHeight = val <= 0
          ? 6.0
          : math.max(8.0, ((size.height - 8) * (val / safeMax)));
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final top = size.height - 1 - barHeight;
      final rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(
        rrect,
        Paint()..color = val <= 0 ? emptyBarColor : barColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyBarsPainter oldDelegate) =>
      oldDelegate.minutes != minutes ||
      oldDelegate.barColor != barColor ||
      oldDelegate.emptyBarColor != emptyBarColor ||
      oldDelegate.baselineColor != baselineColor;
}
