import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../data/quiz_questions.dart';
import '../../ml/bkt_mastery.dart';
import '../../services/mastery_service.dart';
import 'custom_quiz_screen.dart';
import 'quiz_screen.dart';

class TopicsQuizzesScreen extends StatefulWidget {
  const TopicsQuizzesScreen({super.key});

  @override
  State<TopicsQuizzesScreen> createState() => _TopicsQuizzesScreenState();
}

class _TopicsQuizzesScreenState extends State<TopicsQuizzesScreen> {
  Map<String, TopicMastery> _masteries = {};
  bool _isLoadingMasteries = true;

  @override
  void initState() {
    super.initState();
    _loadMasteries();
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
    final mathTopics = QuizQuestionBank.getTopicsForBankSubject('Calculus')
        .where((t) => t.questionCount > 0)
        .toList();
    final scienceTopics = [
      ...QuizQuestionBank.getTopicsForBankSubject('Biology'),
      ...QuizQuestionBank.getTopicsForBankSubject('Physics'),
    ].where((t) => t.questionCount > 0).toList();
    final historyTopics = QuizQuestionBank.getTopicsForBankSubject('History')
        .where((t) => t.questionCount > 0)
        .toList();

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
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
                child: GestureDetector(
                  onTap: () {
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
                      color: AppColors.backgroundDark,
                      borderRadius: BorderRadius.circular(18),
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
                                  color: Colors.white,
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
                          color: Colors.white70,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Custom Quiz Entry Card
              Semantics(
                button: true,
                label: 'Create Custom Quiz',
                child: GestureDetector(
                  key: const Key('custom_quiz_entry_button'),
                  onTap: () {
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
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: context.borderColor),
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

              const SizedBox(height: 24),

              if (mathTopics.isNotEmpty) ...[
                _buildSubjectCategory(
                  context,
                  title: 'Mathematics',
                  icon: Icons.calculate_outlined,
                  color: const Color(0xFFF59E0B),
                  topics: mathTopics,
                ),
                const SizedBox(height: 20),
              ],

              if (scienceTopics.isNotEmpty) ...[
                _buildSubjectCategory(
                  context,
                  title: 'Sciences',
                  icon: Icons.science_outlined,
                  color: const Color(0xFF10B981),
                  topics: scienceTopics,
                ),
                const SizedBox(height: 20),
              ],

              if (historyTopics.isNotEmpty) ...[
                _buildSubjectCategory(
                  context,
                  title: 'Humanities & History',
                  icon: Icons.history_edu_outlined,
                  color: const Color(0xFF6366F1),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: context.textColor,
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
                color: context.cardColor,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: Key('topic_quiz_row_${entry.subject}_${entry.topic}'),
                  borderRadius: BorderRadius.circular(16),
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
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${entry.questionCount} $qWord • ${entry.difficultyLabel} • Mastery: $masteryText',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.textSecondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.accent.withOpacity(0.3),
                            ),
                          ),
                          child: const Text(
                            'Start',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accentDark,
                            ),
                          ),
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
