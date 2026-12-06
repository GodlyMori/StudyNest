import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import '../../models/question_review_item.dart';
import '../../models/topic_mastery_movement.dart';
import '../../services/mastery_service.dart';
import '../../services/recommendation_engine.dart';
import '../materials/materials_screen.dart';
import '../recommendations/recommendations_hub_screen.dart';
import 'quiz_review_screen.dart';
import 'quiz_screen.dart';

class QuizResultsScreen extends StatefulWidget {
  final String subject;
  final String? topic;
  final int score;
  final String grade;
  final List<String> strongTopics;
  final List<String> focusTopics;
  final List<QuestionReviewItem>? reviewItems;
  final bool isDiagnostic;
  final Map<String, int>? subjectMasteries;
  final List<TopicMasteryMovement>? masteryMovements;

  const QuizResultsScreen({
    super.key,
    required this.subject,
    this.topic,
    required this.score,
    required this.grade,
    this.strongTopics = const [],
    this.focusTopics = const [],
    this.reviewItems,
    this.isDiagnostic = false,
    this.subjectMasteries,
    this.masteryMovements,
  });

  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
  List<RecommendationItem> _recommendations = [];
  bool _isLoadingRecommendations = true;
  Map<String, int> _subjectMasteries = {};

  @override
  void initState() {
    super.initState();
    if (widget.subjectMasteries != null) {
      _subjectMasteries = Map<String, int>.from(widget.subjectMasteries!);
    }
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    final list = await RecommendationEngine.getRankedRecommendations();
    Map<String, int> subjectMasteries = Map<String, int>.from(_subjectMasteries);
    if (widget.isDiagnostic && subjectMasteries.isEmpty) {
      final masteries = await MasteryService.loadOrRebuildMasteries();
      const subjects = ['Calculus', 'Biology', 'History', 'Physics'];
      for (final s in subjects) {
        final entries = masteries.values
            .where((m) => m.subject.toLowerCase() == s.toLowerCase())
            .toList();
        if (entries.isNotEmpty) {
          final avg =
              entries.map((m) => m.mastery).reduce((a, b) => a + b) / entries.length;
          subjectMasteries[s] = (avg.clamp(0.0, 1.0) * 100).round();
        }
      }
    }
    if (mounted) {
      setState(() {
        _recommendations = list;
        _subjectMasteries = subjectMasteries;
        _isLoadingRecommendations = false;
      });
    }
  }

  int _parseMinutes(String timeEstimate) {
    final match = RegExp(r'\d+').firstMatch(timeEstimate);
    if (match == null) return 5;
    return int.tryParse(match.group(0)!) ?? 5;
  }

  String _planSummaryText() {
    if (_isLoadingRecommendations) {
      return 'Loading your review plan…';
    }
    if (_recommendations.isEmpty) {
      return 'No topics to review right now.';
    }
    final count = _recommendations.length;
    final totalMinutes = _recommendations.fold<int>(
      0,
      (sum, item) => sum + _parseMinutes(item.timeEstimate),
    );
    final topicWord = count == 1 ? 'topic' : 'topics';
    final minWord = totalMinutes == 1 ? 'minute' : 'minutes';
    return '$count $topicWord, $totalMinutes $minWord total.';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyles = context.textStyles;
    final focusSet = widget.focusTopics.toSet();
    final exclusiveStrong = widget.strongTopics
        .where((t) => !focusSet.contains(t))
        .toSet()
        .toList();
    final exclusiveFocus = focusSet.toList();

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: c.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Image.asset(
              AppAssets.owlCelebrating,
              width: 48,
              height: 48,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) => const SizedBox(),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: StudyPageBody(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageGutter,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                widget.isDiagnostic
                    ? 'Diagnostic complete — your starting level'
                    : 'Your Results',
                textAlign: TextAlign.center,
                style: textStyles.titleLarge?.copyWith(
                  fontSize: 22,
                  color: c.textPrimary,
                ),
              ),

              if (widget.isDiagnostic && _subjectMasteries.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                StudyCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Starting Level by Subject',
                        style: textStyles.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._subjectMasteries.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: textStyles.bodyLarge?.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                '${entry.value}%',
                                style: AppTextStyles.tabular(
                                  textStyles.bodyLarge!.copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: c.amberDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),

              // Proportional circular score ring
              SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ExcludeSemantics(
                      child: CustomPaint(
                        key: const Key('score_ring_paint'),
                        size: const Size(120, 120),
                        painter: ScoreArcPainter(
                          fraction: widget.score.clamp(0, 100) / 100.0,
                          trackColor: c.border,
                          progressColor: c.amberDark,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${widget.score}%',
                          style: AppTextStyles.tabular(
                            textStyles.displayLarge!.copyWith(
                              fontSize: 28,
                              color: c.textPrimary,
                              height: 1.1,
                            ),
                          ),
                        ),
                        Text(
                          widget.grade,
                          style: textStyles.bodySmall?.copyWith(
                            fontSize: 12,
                            height: 1.2,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Strengths & Focus (Mutually exclusive, left-aligned)
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Strengths: ${exclusiveStrong.isNotEmpty ? exclusiveStrong.join(', ') : 'None yet'}',
                      style: textStyles.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Focus: ${exclusiveFocus.isNotEmpty ? exclusiveFocus.join(', ') : 'None yet'}',
                      style: textStyles.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.error,
                      ),
                    ),
                  ],
                ),
              ),

              if (!widget.isDiagnostic &&
                  widget.masteryMovements != null &&
                  widget.masteryMovements!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mastery Progress',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: context.textColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...widget.masteryMovements!.map((movement) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Text(
                            '${movement.subject} — ${movement.topic} ${movement.beforePct}% → ${movement.afterPct}%',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: context.textColor,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Question-Level Review entry (Task 5.1)
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Semantics(
                  button: true,
                  label: 'Review questions',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const Key('review_questions_button'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => QuizReviewScreen(
                              subject: widget.subject,
                              topic: widget.topic,
                              isDiagnostic: widget.isDiagnostic,
                              reviewItems: widget.reviewItems ?? [],
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: context.surfaceMutedColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.rate_review_outlined,
                                    color: context.textColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Review Questions',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: context.textColor,
                                      ),
                                    ),
                                    Text(
                                      (widget.reviewItems != null && widget.reviewItems!.isNotEmpty)
                                          ? '${widget.reviewItems!.length} questions answered'
                                          : 'View detailed explanations',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Recommended Review Plan (Dark card)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.backgroundDark,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recommended Review Plan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _planSummaryText(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textLightMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      button: true,
                      label: 'Start recommended review plan',
                      excludeSemantics: true,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            // Actually start the plan (navigates to Materials per Figma)
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MaterialsScreen(
                                  recommendations: _recommendations.isNotEmpty
                                      ? _recommendations
                                      : null,
                                ),
                              ),
                            );
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: AppSizes.touchTargetAndroid,
                              minHeight: AppSizes.touchTargetAndroid,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 12,
                              ),
                              child: Text(
                                'Start plan',
                                style: textStyles.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: c.amber,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ML Recommendations Hub Header (clickable)
              Semantics(
                button: true,
                label: 'Open ML Recommendations Hub',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RecommendationsHubScreen(
                          initialRecommendations:
                              _recommendations.isNotEmpty ? _recommendations : null,
                        ),
                      ),
                    ).then((_) => _loadRecommendations());
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.touchTargetAndroid,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ML Recommendations Hub',
                            style: TextStyle(
                              fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: context.textColor,
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: context.textSecondaryColor,
                      ),
                    ],
                  ),
                ),
                ),
              ),
              ),
              const SizedBox(height: 12),

              if (_isLoadingRecommendations)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.0),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                )
              else if (_recommendations.isNotEmpty)
                ..._recommendations.take(3).map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: _buildRecommendationItem(
                      context,
                      title: '${item.subject} — ${item.topic}',
                      subtitle: '${item.priority}, ${item.timeEstimate}',
                      actionLabel: 'Retake',
                      actionColor: item.priority == 'High priority'
                          ? c.errorText
                          : c.emeraldText,
                      subject: item.subject,
                      topic: item.topic,
                    ),
                  );
                })
              else
                Container(
                  key: const Key('results_recommendations_empty'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(color: c.border, width: AppBorders.hairline),
                  ),
                  child: Text(
                    'No recommendations yet. Complete a quiz to get personalized review topics.',
                    style: textStyles.bodySmall?.copyWith(color: c.textSecondary),
                  ),
                ),

              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationItem(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String actionLabel,
    required Color actionColor,
    required String subject,
    String? topic,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textSecondaryColor,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Retake $subject quiz',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.chip),
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => QuizScreen(
                      subject: subject,
                      topic: topic,
                    ),
                  ),
                ).then((_) => _loadRecommendations());
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSizes.touchTargetAndroid,
                  minHeight: AppSizes.touchTargetAndroid,
                ),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Text(
                    actionLabel,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: actionColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws a circular background track and a proportional clockwise score arc.
class ScoreArcPainter extends CustomPainter {
  final double fraction;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const ScoreArcPainter({
    required this.fraction,
    required this.trackColor,
    required this.progressColor,
    this.strokeWidth = 8.0,
  });

  double get sweepAngle => 2 * math.pi * fraction.clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = sweepAngle;
    if (sweep <= 0) return;

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant ScoreArcPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
