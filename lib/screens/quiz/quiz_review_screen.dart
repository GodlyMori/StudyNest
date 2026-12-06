import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../data/quiz_questions.dart';
import '../../models/question_review_item.dart';
import 'quiz_screen.dart';

/// Question-Level Review Screen (Task 5.1).
///
/// Lists every question from a completed quiz with metadata (hint used, time taken),
/// an honest empty state when there are 0 items, and a Retake action.
class QuizReviewScreen extends StatelessWidget {
  final String subject;
  final String? topic;
  final bool isDiagnostic;
  final List<QuestionReviewItem> reviewItems;

  const QuizReviewScreen({
    super.key,
    required this.subject,
    this.topic,
    this.isDiagnostic = false,
    required this.reviewItems,
  });

  String _formatTime(int timeTakenMs) {
    final safeMs = timeTakenMs < 0 ? 0 : timeTakenMs;
    return '${(safeMs / 1000).toStringAsFixed(1)}s';
  }

  void _retakeQuiz(BuildContext context) {
    if (isDiagnostic || subject.trim().toLowerCase() == 'diagnostic') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const QuizScreen(isDiagnostic: true),
        ),
      );
      return;
    }

    final parsed = QuizQuestionBank.parseSubjectAndTopic(subject);
    String? resolvedTopic = topic?.trim();
    if (resolvedTopic == null || resolvedTopic.isEmpty) {
      resolvedTopic = parsed.topic;
    }
    if ((resolvedTopic == null || resolvedTopic.isEmpty) &&
        reviewItems.isNotEmpty) {
      final topics = reviewItems.map((i) => i.question.topic).toSet();
      if (topics.length == 1) {
        resolvedTopic = topics.first;
      }
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizScreen(
          subject: parsed.subject.isNotEmpty ? parsed.subject : subject,
          topic: resolvedTopic,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (reviewItems.isEmpty) {
      return Scaffold(
        backgroundColor: context.scaffoldBackgroundColor,
        appBar: AppBar(
          leading: Semantics(
            button: true,
            label: 'Back',
            child: IconButton(
              tooltip: 'Back',
              icon: Icon(Icons.arrow_back, color: context.textColor),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          title: Text(
            '$subject Review',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: context.textColor,
            ),
          ),
        ),
        body: Center(
          key: const Key('quiz_review_empty_state'),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.rate_review_outlined,
                  size: 48,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  'No questions to review yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.textColor,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Answer questions in a quiz to review explanations, timing, and hints here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  key: const Key('quiz_review_retake_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textDark,
                    minimumSize: const Size(
                      AppSizes.touchTargetAndroid,
                      AppSizes.touchTargetIos,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    _retakeQuiz(context);
                  },
                  child: const Text(
                    'Retake Quiz',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Sort missed questions first, followed by correctly answered questions
    final sortedItems = List<QuestionReviewItem>.from(reviewItems)
      ..sort((a, b) {
        if (!a.isCorrect && b.isCorrect) return -1;
        if (a.isCorrect && !b.isCorrect) return 1;
        return 0;
      });

    final missedCount = reviewItems.where((i) => !i.isCorrect).length;
    final correctCount = reviewItems.where((i) => i.isCorrect).length;

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: Semantics(
          button: true,
          label: 'Back',
          child: IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: context.textColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          '$subject Review',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary pill bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryMetric(
                      label: 'Total Questions',
                      value: '${reviewItems.length}',
                      color: context.textColor,
                    ),
                    _buildSummaryMetric(
                      label: 'Correct',
                      value: '$correctCount',
                      color: AppColors.success,
                    ),
                    _buildSummaryMetric(
                      label: 'Missed',
                      value: '$missedCount',
                      color: missedCount > 0 ? AppColors.error : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Section header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question Breakdown',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: context.textColor,
                    ),
                  ),
                  Text(
                    missedCount > 0
                        ? '$missedCount missed shown first'
                        : 'All $correctCount correct',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: missedCount > 0
                          ? context.errorTextColor
                          : context.emeraldTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ...sortedItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14.0),
                  child: _buildQuestionReviewCard(context, index + 1, item),
                );
              }),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  key: const Key('quiz_review_retake_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textDark,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _retakeQuiz(context),
                  child: const Text(
                    'Retake Quiz',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryMetric({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionReviewCard(BuildContext context, int displayIndex, QuestionReviewItem item) {
    final isCorrect = item.isCorrect;
    final cardBorderColor = isCorrect
        ? context.borderColor
        : AppColors.error.withOpacity(0.5);
    final statusColor = isCorrect
        ? context.emeraldTextColor
        : context.errorTextColor;
    final statusText = isCorrect ? 'Correct' : 'Missed';
    final formattedTime = _formatTime(item.timeTakenMs);
    final hintLabel = item.hintUsed ? 'Hint used' : 'No hint';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorderColor, width: isCorrect ? 1.0 : 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Topic and Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceMutedColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.question.topic,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textOnMutedColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCorrect
                      ? context.emeraldTintColor
                      : context.errorTintColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        isCorrect ? Icons.check_circle : Icons.cancel,
                        size: 14,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Metadata row: Time taken & Hint usage
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.timer_outlined,
                      size: 13,
                      color: context.textSecondaryColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Time: $formattedTime',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondaryColor,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.lightbulb_outlined,
                      size: 13,
                      color: item.hintUsed
                          ? context.amberAccentTextColor
                          : context.textSecondaryColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    hintLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: item.hintUsed
                          ? context.amberAccentTextColor
                          : context.textSecondaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Question Text
          Text(
            item.question.questionText,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.textColor,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 12),

          // Student's answer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isCorrect
                  ? (context.isDark ? AppColors.success.withOpacity(0.2) : AppColors.successLight.withOpacity(0.5))
                  : (context.isDark ? AppColors.error.withOpacity(0.2) : AppColors.errorLight.withOpacity(0.5)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Answer: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                Expanded(
                  child: Text(
                    item.studentAnswerText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Correct answer (if missed)
          if (!isCorrect) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: context.isDark ? AppColors.success.withOpacity(0.2) : AppColors.successLight.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Correct Answer: ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item.correctAnswerText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Explanation
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.surfaceMutedColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Explanation',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: context.textOnMutedColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.question.explanation,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: context.textColor,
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
