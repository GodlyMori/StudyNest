import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import '../../data/quiz_questions.dart';
import '../../ml/bkt_mastery.dart';
import '../../services/mastery_service.dart';
import 'custom_quiz_screen.dart';
import 'quiz_screen.dart';

class TopicsQuizzesScreen extends StatefulWidget {
  final String? initialTopic;
  final String? initialSubject;

  const TopicsQuizzesScreen({
    super.key,
    this.initialTopic,
    this.initialSubject,
  });

  @override
  State<TopicsQuizzesScreen> createState() => _TopicsQuizzesScreenState();
}

class _TopicsQuizzesScreenState extends State<TopicsQuizzesScreen> {
  Map<String, TopicMastery> _masteries = {};
  bool _isLoadingMasteries = true;
  late bool _isFocusedOnTopic;

  @override
  void initState() {
    super.initState();
    _isFocusedOnTopic =
        widget.initialTopic != null && widget.initialTopic!.trim().isNotEmpty;
    _loadMasteries();
  }

  @override
  void didUpdateWidget(TopicsQuizzesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTopic != oldWidget.initialTopic ||
        widget.initialSubject != oldWidget.initialSubject) {
      setState(() {
        _isFocusedOnTopic =
            widget.initialTopic != null && widget.initialTopic!.trim().isNotEmpty;
      });
    }
  }

  Future<void> _loadMasteries() async {
    try {
      final map = await MasteryService.loadOrRebuildMasteries();
      if (!mounted) return;
      setState(() {
        _masteries = map;
        _isLoadingMasteries = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingMasteries = false;
      });
    }
  }

  String _masteryLabelFor(String subject, String topic) {
    if (_isLoadingMasteries) return '—';
    final key = TopicMastery.topicKey(subject, topic);
    final entry = _masteries[key];
    if (entry == null) return '—';
    return '${(entry.mastery.clamp(0.0, 1.0) * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final allMathTopics = QuizQuestionBank.getTopicsForBankSubject('Calculus')
        .where((t) => t.questionCount > 0)
        .toList();
    final allScienceTopics = [
      ...QuizQuestionBank.getTopicsForBankSubject('Biology'),
      ...QuizQuestionBank.getTopicsForBankSubject('Physics'),
    ].where((t) => t.questionCount > 0).toList();
    final allHistoryTopics = QuizQuestionBank.getTopicsForBankSubject('History')
        .where((t) => t.questionCount > 0)
        .toList();

    final rawTopic = widget.initialTopic?.trim() ?? '';
    final rawSubject = widget.initialSubject?.trim() ?? '';
    var mathTopics = allMathTopics;
    var scienceTopics = allScienceTopics;
    var historyTopics = allHistoryTopics;
    bool showingFocusedTopic = false;

    if (_isFocusedOnTopic && rawTopic.isNotEmpty) {
      bool matchesEntry(({String subject, String topic, int questionCount, String difficultyLabel}) e, {bool requireSubject = false}) {
        final topicMatch = e.topic.toLowerCase() == rawTopic.toLowerCase();
        if (!topicMatch) return false;
        if (requireSubject && rawSubject.isNotEmpty) {
          return e.subject.toLowerCase() == rawSubject.toLowerCase();
        }
        return true;
      }

      final requireSubj = rawSubject.isNotEmpty &&
          [...allMathTopics, ...allScienceTopics, ...allHistoryTopics]
              .any((e) => matchesEntry(e, requireSubject: true));

      final fMath = allMathTopics.where((e) => matchesEntry(e, requireSubject: requireSubj)).toList();
      final fSci = allScienceTopics.where((e) => matchesEntry(e, requireSubject: requireSubj)).toList();
      final fHist = allHistoryTopics.where((e) => matchesEntry(e, requireSubject: requireSubj)).toList();

      if (fMath.isNotEmpty || fSci.isNotEmpty || fHist.isNotEmpty) {
        mathTopics = fMath;
        scienceTopics = fSci;
        historyTopics = fHist;
        showingFocusedTopic = true;
      }
    }

    final c = context.colors;
    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      body: SafeArea(
        child: StudyPageBody(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageGutter,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (Navigator.canPop(context)) ...[
                          Semantics(
                            button: true,
                            label: 'Back',
                            child: IconButton(
                              tooltip: 'Back',
                              icon: Icon(
                                Icons.arrow_back,
                                color: context.textColor,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Quizzes & Topics',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pick a topic from the bank to start a quiz.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.textSecondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    AppAssets.owlThinking,
                    width: 44,
                    height: 44,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Diagnostic Assessment Banner
              Semantics(
                button: true,
                label: 'Start Diagnostic Quiz',
                excludeSemantics: true,
                child: Material(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const QuizScreen(isDiagnostic: true),
                        ),
                      ).then((_) => _loadMasteries());
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(
                          color: AppColors.borderDark,
                          width: AppBorders.hairline,
                        ),
                      ),
                      child: const Row(
                        children: [
                          _DiagnosticIconBox(),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Diagnostic Quiz',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textLight,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Evaluate all topics for personalized ML study plans',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textLightMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            color: AppColors.textLightMuted,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Custom Quiz Entry Card
              Semantics(
                button: true,
                label: 'Create Custom Quiz',
                excludeSemantics: true,
                child: Material(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const Key('custom_quiz_entry_button'),
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CustomQuizScreen(),
                        ),
                      ).then((_) => _loadMasteries());
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(color: c.border, width: AppBorders.hairline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: context.surfaceMutedColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.tune,
                            color: context.isDark
                                ? AppColors.accent
                                : AppColors.primary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Custom Quiz',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Target specific topics, difficulty, and quiz length',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.textSecondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          color: context.textSecondaryColor,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              if (showingFocusedTopic) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.amberTint,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(
                      color: c.amber.withOpacity(0.4),
                      width: AppBorders.hairline,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Showing topic: $rawTopic',
                          style: context.textStyles.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('show_all_topics_button'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _isFocusedOnTopic = false);
                        },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(
                            AppSizes.touchTargetAndroid,
                            AppSizes.touchTargetIos,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        child: Text(
                          'Show all',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: c.amberDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (mathTopics.isNotEmpty) ...[
                _buildSubjectCategory(
                  context,
                  title: 'Mathematics',
                  icon: Icons.calculate_outlined,
                  color: c.amberDark,
                  topics: mathTopics,
                ),
                const SizedBox(height: 20),
              ],

              if (scienceTopics.isNotEmpty) ...[
                _buildSubjectCategory(
                  context,
                  title: 'Sciences',
                  icon: Icons.science_outlined,
                  color: c.emeraldUi,
                  topics: scienceTopics,
                ),
                const SizedBox(height: 20),
              ],

              if (historyTopics.isNotEmpty) ...[
                _buildSubjectCategory(
                  context,
                  title: 'Humanities & History',
                  icon: Icons.history_edu_outlined,
                  color: c.textPrimary,
                  topics: historyTopics,
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectCategory(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required List<({String subject, String topic, int questionCount, String difficultyLabel})> topics,
  }) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: c.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...topics.map((entry) {
          final displayName = '${entry.subject} — ${entry.topic}';
          final qWord = entry.questionCount == 1 ? 'Q' : 'Qs';
          final masteryText = _masteryLabelFor(entry.subject, entry.topic);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Semantics(
              button: true,
              label: 'Start $displayName quiz',
              child: Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                child: InkWell(
                  key: Key('topic_quiz_row_${entry.subject}_${entry.topic}'),
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => QuizScreen(
                          subject: entry.subject,
                          topic: entry.topic,
                        ),
                      ),
                    ).then((_) => _loadMasteries());
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(color: c.border, width: AppBorders.hairline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: context.textStyles.bodyLarge?.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${entry.questionCount} $qWord, ${entry.difficultyLabel}, Mastery $masteryText',
                                style: AppTextStyles.tabular(
                                  context.textStyles.bodySmall!.copyWith(
                                    fontSize: 12,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const StudyBadge(
                          label: 'Start',
                          tone: StudyBadgeTone.amber,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _DiagnosticIconBox extends StatelessWidget {
  const _DiagnosticIconBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.psychology,
        color: AppColors.textDark,
        size: 28,
      ),
    );
  }
}
