import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../data/quiz_questions.dart';
import '../../models/quiz_question.dart';
import '../../ml/bkt_mastery.dart';
import '../../ml/question_selector.dart';
import '../../models/question_review_item.dart';
import '../../models/topic_mastery_movement.dart';
import '../../services/supabase_service.dart';
import '../../services/guest_score_service.dart';
import '../../services/recommendation_engine.dart';
import '../../services/attempt_sync_service.dart';
import '../../services/mastery_service.dart';
import '../../services/xp_service.dart';
import '../owl_chat/owl_chat_screen.dart';
import 'quiz_results_screen.dart';

class QuizScreen extends StatefulWidget {
  final String subject;

  /// Whether questions are adaptively selected based on student BKT mastery
  /// and item difficulty.
  final bool isAdaptive;

  /// Optional filtered question pool for custom quizzes (Task 5.2).
  final List<QuizQuestion>? customPool;

  /// Optional custom quiz target question count (Task 5.2).
  final int? targetQuestionCount;

  /// Optional callback invoked when the quiz finishes with (correctCount, totalCount).
  final void Function(int score, int total)? onQuizCompleted;

  /// Whether this quiz is running in diagnostic mode (Task: Real diagnostic quiz).
  final bool isDiagnostic;

  /// Optional pre-quiz mastery snapshot for testing or instant availability.
  final Map<String, TopicMastery>? initialMasteries;

  const QuizScreen({
    super.key,
    this.subject = 'Calculus',
    this.isAdaptive = true,
    this.customPool,
    this.targetQuestionCount,
    this.onQuizCompleted,
    this.isDiagnostic = false,
    this.initialMasteries,
  });

  static String calculateGrade(int score) {
    if (score >= 90) return 'Grade A';
    if (score >= 80) return 'Grade B';
    if (score >= 70) return 'Grade C';
    if (score >= 60) return 'Grade D';
    return 'Grade F';
  }

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<QuizQuestion> _questions;
  int _currentQuestionIndex = 0;
  int? _selectedOptionIndex;
  bool _isAnswered = false;
  int _correctCount = 0;
  final Set<String> _strongTopics = {};
  final Set<String> _focusTopics = {};
  final List<QuestionReviewItem> _reviewItems = [];

  // Adaptive question selection state
  late List<QuizQuestion> _pool;
  final Set<String> _servedQuestionIds = {};
  Map<String, double> _cachedMasteries = {};
  List<String> _recentAttemptIds = [];

  late int _targetTotalQuestions;

  // Countdown timer: 04:32 (272 seconds)
  Timer? _countdownTimer;
  int _secondsRemaining = 272;
  bool _isFinishing = false;

  // Per-question tracking for V2 question_attempts logging & SM-2 scheduling
  late final String _quizSessionId = 'quiz_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
  final Stopwatch _questionStopwatch = Stopwatch();
  bool _hintUsedForCurrentQuestion = false;
  final Map<String, ({int correct, int total, int hints})> _topicSessionStats = {};
  final Map<String, String> _topicSubjects = {};
  Map<String, TopicMastery> _preQuizMasteries = {};
  final Map<String, TopicMastery> _sessionMasteries = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialMasteries != null) {
      _preQuizMasteries = Map<String, TopicMastery>.from(widget.initialMasteries!);
    }
    if (widget.isDiagnostic) {
      _pool = widget.customPool ?? QuizQuestionBank.buildDiagnosticPool();
      _targetTotalQuestions = min(
        widget.targetQuestionCount ?? 8,
        _pool.length,
      );
    } else if (widget.customPool != null) {
      _pool = List<QuizQuestion>.from(widget.customPool!);
      _targetTotalQuestions = min(
        widget.targetQuestionCount ?? 10,
        _pool.length,
      );
    } else {
      _pool = QuizQuestionBank.getQuestionsForSubject(widget.subject);
      _targetTotalQuestions = min(10, _pool.length);
    }

    // Scale timer allowance derived from default per-question rate (272s / 10q)
    const int defaultTotalQuestions = 10;
    const int defaultTimerSeconds = 272;
    const perQuestionAllowance = defaultTimerSeconds / defaultTotalQuestions;
    _secondsRemaining = (_targetTotalQuestions * perQuestionAllowance).round();

    if (_pool.isEmpty) {
      _questions = [];
      _startTimer();
      return;
    }

    final isDiag = widget.isDiagnostic || widget.subject.toLowerCase().contains('diagnostic');

    if (widget.isAdaptive) {
      // Pick the first question adaptively (diagnostic starts at medium difficulty 2)
      final firstQ = QuestionSelector.pickNextQuestion(
            availablePool: _pool,
            servedInCurrentQuiz: _servedQuestionIds,
            isDiagnostic: isDiag,
          ) ??
          _pool.first;
      _questions = [firstQ];
      _servedQuestionIds.add(firstQ.id);
      _loadMasteriesAndHistory();
    } else {
      _questions = _pool.take(_targetTotalQuestions).toList();
      _loadMasteriesAndHistory();
    }

    _hintUsedForCurrentQuestion = false;
    _questionStopwatch
      ..reset()
      ..start();
    _startTimer();
  }

  Future<void> _loadMasteriesAndHistory() async {
    try {
      final masteries = await MasteryService.loadOrRebuildMasteries();
      final attempts = await AttemptSyncService.logger.getAttempts();
      if (!mounted) return;
      setState(() {
        if (_preQuizMasteries.isEmpty) {
          _preQuizMasteries = Map<String, TopicMastery>.from(masteries);
        }
        _cachedMasteries = masteries.map((k, v) => MapEntry(v.topic, v.mastery));
        _recentAttemptIds = attempts.map((a) => a.questionId).toList();
      });
    } catch (_) {
      // Non-critical background load; fallback defaults will be used.
    }
  }

  void _startTimer() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        _finishQuiz();
      }
    });
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    return '$mStr:$sStr';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _onOptionTapped(int index) {
    if (_isAnswered || _isFinishing) return;

    _questionStopwatch.stop();
    final timeTakenMs = _questionStopwatch.elapsedMilliseconds;
    final hintUsed = _hintUsedForCurrentQuestion;

    final question = _questions[_currentQuestionIndex];
    final isCorrect = (index == question.correctOptionIndex);

    setState(() {
      _selectedOptionIndex = index;
      _isAnswered = true;
      if (isCorrect) {
        _correctCount++;
        _strongTopics.add(question.topic);
      } else {
        _focusTopics.add(question.topic);
      }
    });

    _reviewItems.add(
      QuestionReviewItem(
        question: question,
        selectedOptionIndex: index,
        isCorrect: isCorrect,
        hintUsed: hintUsed,
        timeTakenMs: timeTakenMs,
      ),
    );

    final prevTopicStats = _topicSessionStats[question.topic] ??
        (correct: 0, total: 0, hints: 0);
    _topicSessionStats[question.topic] = (
      correct: prevTopicStats.correct + (isCorrect ? 1 : 0),
      total: prevTopicStats.total + 1,
      hints: prevTopicStats.hints + (hintUsed ? 1 : 0),
    );
    _topicSubjects[question.topic] = question.subject;

    // Record topic performance into recommendation engine
    RecommendationEngine.recordAnswer(
      subject: question.subject,
      topic: question.topic,
      isCorrect: isCorrect,
    );

    // Update in-memory session mastery immediately
    final key = TopicMastery.topicKey(question.subject, question.topic);
    final model = MasteryService.tracker.model;
    final priorMastery = _sessionMasteries[key]?.mastery ??
        _preQuizMasteries[key]?.mastery ??
        model.params.pInit;
    final nextMastery = model.updateMastery(
      priorMastery,
      correct: isCorrect,
      hintUsed: hintUsed,
    );
    _sessionMasteries[key] = TopicMastery(
      userId: SupabaseService.instance.currentUser?.id,
      subject: question.subject,
      topic: question.topic,
      mastery: nextMastery,
      updatedAt: DateTime.now().toUtc(),
    );

    // Log per-question attempt and update BKT mastery immediately
    AttemptSyncService.logger
        .logAttempt(
      questionId: question.id,
      subject: question.subject,
      topic: question.topic,
      correct: isCorrect,
      timeTakenMs: timeTakenMs,
      hintUsed: hintUsed,
      quizId: _quizSessionId,
      difficulty: question.difficulty,
    )
        .then((attempt) {
      return MasteryService.tracker.recordAttempt(attempt);
    });
  }

  void _showOwlHintDialog() {
    _hintUsedForCurrentQuestion = true;
    final question = _questions[_currentQuestionIndex];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Image.asset(
              AppAssets.owlThinking,
              width: 36,
              height: 36,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.school, color: AppColors.accent),
            ),
            const SizedBox(width: 10),
            const Text(
              'Owl\'s Hint',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: Text(
          'Topic: ${question.topic}\n\n${question.explanation}',
          style: TextStyle(fontSize: 14, height: 1.4, color: context.textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  void _handleNext() {
    if (!_isAnswered) return;

    if (widget.isAdaptive) {
      if (_questions.length < _targetTotalQuestions) {
        final isDiag = widget.isDiagnostic || widget.subject.toLowerCase().contains('diagnostic');
        final nextQ = QuestionSelector.pickNextQuestion(
          availablePool: _pool,
          servedInCurrentQuiz: _servedQuestionIds,
          topicMasteries: _cachedMasteries,
          recentAttemptIds: _recentAttemptIds,
          isDiagnostic: isDiag,
        );

        if (nextQ != null) {
          setState(() {
            _questions.add(nextQ);
            _servedQuestionIds.add(nextQ.id);
            _currentQuestionIndex++;
            _selectedOptionIndex = null;
            _isAnswered = false;
            _hintUsedForCurrentQuestion = false;
          });
          _questionStopwatch
            ..reset()
            ..start();
          return;
        }
      }
      _finishQuiz();
    } else {
      if (_currentQuestionIndex + 1 < _questions.length) {
        setState(() {
          _currentQuestionIndex++;
          _selectedOptionIndex = null;
          _isAnswered = false;
          _hintUsedForCurrentQuestion = false;
        });
        _questionStopwatch
          ..reset()
          ..start();
      } else {
        _finishQuiz();
      }
    }
  }

  Future<void> _finishQuiz() async {
    if (_isFinishing) return;
    _isFinishing = true;
    _countdownTimer?.cancel();

    final total = widget.isAdaptive
        ? _targetTotalQuestions
        : (_questions.isEmpty ? 10 : _questions.length);
    final score = total > 0 ? ((_correctCount / total) * 100).round() : 0;
    final grade = QuizScreen.calculateGrade(score);

    final displaySubject = widget.isDiagnostic ? 'Diagnostic' : widget.subject;

    // Combine pre-quiz masteries with local session updates to form the fresh mastery map
    final freshMasteries = Map<String, TopicMastery>.from(_preQuizMasteries)
      ..addAll(_sessionMasteries);

    // Update in-memory cache so subsequent screens (results, hub) have access to fresh data
    MasteryService.updateCache(freshMasteries);

    Map<String, int>? subjectMasteries;
    List<TopicMasteryMovement>? masteryMovements;

    if (widget.isDiagnostic) {
      const subjects = ['Calculus', 'Biology', 'History', 'Physics'];
      final map = <String, int>{};
      for (final s in subjects) {
        final entries = freshMasteries.values
            .where((m) => m.subject.toLowerCase() == s.toLowerCase())
            .toList();
        if (entries.isNotEmpty) {
          final avg =
              entries.map((m) => m.mastery).reduce((a, b) => a + b) / entries.length;
          map[s] = (avg.clamp(0.0, 1.0) * 100).round();
        }
      }
      subjectMasteries = map;
    } else {
      masteryMovements = TopicMasteryMovement.computeMovements(
        beforeMasteries: _preQuizMasteries,
        afterMasteries: freshMasteries,
        attemptedTopics: _topicSessionStats.keys,
        topicSubjects: _topicSubjects,
        defaultSubject: widget.subject,
      );
    }

    widget.onQuizCompleted?.call(_correctCount, total);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => QuizResultsScreen(
          subject: displaySubject,
          score: score,
          grade: grade,
          strongTopics: _strongTopics.toList(),
          focusTopics: _focusTopics.toList(),
          reviewItems: _reviewItems,
          isDiagnostic: widget.isDiagnostic,
          subjectMasteries: subjectMasteries,
          masteryMovements: masteryMovements,
        ),
      ),
    );

    // Run persistence chain in background without awaiting before navigation
    unawaited(persistQuizCompletion(
      displaySubject: displaySubject,
      score: score,
      grade: grade,
      topicSessionStats: Map.from(_topicSessionStats),
      topicSubjects: Map.from(_topicSubjects),
      defaultSubject: widget.subject,
    ));
  }

  /// Background persistence chain for completed quizzes.
  /// Runs asynchronously without blocking the UI transition to the results screen.
  static Future<void> persistQuizCompletion({
    required String displaySubject,
    required int score,
    required String grade,
    required Map<String, ({int correct, int total, int hints})> topicSessionStats,
    required Map<String, String> topicSubjects,
    required String defaultSubject,
  }) async {
    try {
      final user = SupabaseService.instance.currentUser;
      if (user == null) {
        await GuestScoreService.saveGuestScore(
          subject: displaySubject,
          score: score,
          grade: grade,
        );
      } else {
        await GuestScoreService.saveGuestScore(
          subject: displaySubject,
          score: score,
          grade: grade,
        );
        await GuestScoreService.migrateGuestScoresToAccount(user.id);
      }
    } catch (e) {
      debugPrint('Background quiz persistence error (score): $e');
    }

    try {
      for (final entry in topicSessionStats.entries) {
        final topicSubject = topicSubjects[entry.key] ?? defaultSubject;
        await MasteryService.tracker.recordTopicReview(
          subject: topicSubject,
          topic: entry.key,
          correctCount: entry.value.correct,
          totalCount: entry.value.total,
          hintCount: entry.value.hints,
        );
      }
    } catch (e) {
      debugPrint('Background quiz persistence error (topic reviews): $e');
    }

    try {
      await XpService.recordQuizFinish();
    } catch (e) {
      debugPrint('Background quiz persistence error (XP): $e');
    }

    try {
      await MasteryService.loadOrRebuildMasteries(forceRefresh: true);
    } catch (e) {
      debugPrint('Background quiz persistence error (mastery refresh): $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No questions available.')),
      );
    }

    final question = _questions[_currentQuestionIndex];
    final totalDisplay =
        widget.isAdaptive ? _targetTotalQuestions : _questions.length;
    final progress = (_currentQuestionIndex + 1) / totalDisplay;
    final isLastQuestion = (_currentQuestionIndex + 1 == totalDisplay);

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Back button & Owl Mascot
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    button: true,
                    label: 'Leave quiz',
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Row(
                        children: [
                          const Icon(Icons.arrow_back, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            widget.subject,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Chat with Owl AI',
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const OwlChatScreen()),
                        );
                      },
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: Image.asset(
                          AppAssets.owlSitting,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.school, color: AppColors.accent),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Title
              Text(
                '${widget.subject} Quiz',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),

              const SizedBox(height: 12),

              // Progress details & Countdown Timer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentQuestionIndex + 1} of $totalDisplay',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        _formatTimer(_secondsRemaining),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _secondsRemaining <= 30
                              ? AppColors.error
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: context.borderColor,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                ),
              ),

              const SizedBox(height: 20),

              // Question Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        question.topic,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      question.questionText,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: context.textColor,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Options List with Instant Feedback (Figma frame 33)
              ...List.generate(question.options.length, (index) {
                final isSelected = (_selectedOptionIndex == index);
                final isCorrectOption = (index == question.correctOptionIndex);

                Color bgColor = context.cardColor;
                Color borderColor = context.borderColor;
                Color textColor = context.textColor;
                Widget? trailingIcon;

                if (_isAnswered) {
                  if (isCorrectOption) {
                    bgColor = context.isDark ? AppColors.success.withOpacity(0.2) : AppColors.successLight;
                    borderColor = AppColors.success;
                    textColor = context.isDark ? Colors.white : AppColors.textDark;
                    trailingIcon = const Icon(Icons.check_circle, color: AppColors.success, size: 20);
                  } else if (isSelected) {
                    bgColor = context.isDark ? AppColors.error.withOpacity(0.2) : AppColors.errorLight;
                    borderColor = AppColors.error;
                    textColor = AppColors.error;
                    trailingIcon = const Icon(Icons.cancel, color: AppColors.error, size: 20);
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: 'Option ${String.fromCharCode(65 + index)}: ${question.options[index]}',
                    child: GestureDetector(
                      key: Key('quiz_option_$index'),
                      onTap: () => _onOptionTapped(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: borderColor,
                            width: (_isAnswered && (isCorrectOption || isSelected)) ? 2.0 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                question.options[index],
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: (isSelected || (_isAnswered && isCorrectOption))
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                  color: textColor,
                                ),
                              ),
                            ),
                            if (trailingIcon != null) trailingIcon,
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),

              // Correct/Wrong Explanation Banner (Figma frame 33)
              if (_isAnswered) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: (_selectedOptionIndex == question.correctOptionIndex)
                        ? (context.isDark ? AppColors.success.withOpacity(0.2) : AppColors.successLight)
                        : (context.isDark ? AppColors.error.withOpacity(0.2) : AppColors.errorLight),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (_selectedOptionIndex == question.correctOptionIndex)
                          ? AppColors.success.withOpacity(0.4)
                          : AppColors.error.withOpacity(0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            (_selectedOptionIndex == question.correctOptionIndex)
                                ? Icons.check_circle
                                : Icons.info_outline,
                            size: 18,
                            color: (_selectedOptionIndex == question.correctOptionIndex)
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            (_selectedOptionIndex == question.correctOptionIndex)
                                ? 'Correct!'
                                : 'Incorrect',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: (_selectedOptionIndex == question.correctOptionIndex)
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        question.explanation,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: context.textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Next question / Finish button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: Semantics(
                  button: true,
                  label: isLastQuestion ? 'Finish Quiz' : 'Next question',
                  excludeSemantics: true,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isAnswered ? (context.isDark ? AppColors.accent : AppColors.backgroundDark) : context.borderColor,
                      foregroundColor: _isAnswered ? (context.isDark ? AppColors.textDark : Colors.white) : (context.isDark ? AppColors.textLightMuted : Colors.white),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _isAnswered ? _handleNext : null,
                    child: Text(
                      isLastQuestion ? 'Finish Quiz →' : 'Next question →',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Ask Owl for a Hint
              SizedBox(
                width: double.infinity,
                height: 54,
                child: Semantics(
                  button: true,
                  label: 'Ask Owl for a Hint',
                  excludeSemantics: true,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: context.isDark ? context.cardColor : AppColors.accentLight,
                      side: BorderSide(color: AppColors.accent.withOpacity(0.4)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _showOwlHintDialog,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lightbulb_outline, color: AppColors.accentDark, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Ask Owl for a Hint',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
