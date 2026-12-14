import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import '../../data/quiz_questions.dart';
import '../../models/quiz_question.dart';
import '../../ml/bkt_mastery.dart';
import '../../ml/question_attempt.dart';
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

  /// Optional topic within [subject] to narrow the quiz pool (Items 1 & 6).
  final String? topic;

  /// Optional seeded [Random] for diagnostic pool shuffling in tests (Item 3).
  @visibleForTesting
  final Random? diagnosticRandom;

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

  /// Optional stopwatch override for deterministic question-timing tests.
  @visibleForTesting
  final Stopwatch? questionStopwatch;

  const QuizScreen({
    super.key,
    this.subject = 'Calculus',
    this.topic,
    this.diagnosticRandom,
    this.isAdaptive = true,
    this.customPool,
    this.targetQuestionCount,
    this.onQuizCompleted,
    this.isDiagnostic = false,
    this.initialMasteries,
    this.questionStopwatch,
  });

  static String calculateGrade(int score) {
    if (score >= 90) return 'Grade A';
    if (score >= 80) return 'Grade B';
    if (score >= 70) return 'Grade C';
    if (score >= 60) return 'Grade D';
    return 'Grade F';
  }

  /// Builds a non-spoiling first-step clue from question metadata without
  /// revealing [QuizQuestion.explanation] or the correct option.
  static String buildHintForQuestion(QuizQuestion question) {
    final lowerTopic = question.topic.toLowerCase();
    final lowerSubj = question.subject.toLowerCase();

    final String strategy;
    if (lowerTopic.contains('derivative')) {
      strategy =
          'Recall the power, product, quotient, or chain rule for rates of change and apply it step by step.';
    } else if (lowerTopic.contains('integral')) {
      strategy =
          'Think of antidifferentiation in reverse, and check whether substitution or the constant "+ C" applies.';
    } else if (lowerTopic.contains('limit')) {
      strategy =
          'Test direct substitution first; for indeterminate forms like 0/0, factor, simplify, or apply standard trigonometric limits.';
    } else if (lowerTopic.contains('cell')) {
      strategy =
          'Match each organelle or membrane structure to its core cellular function (energy, synthesis, or transport).';
    } else if (lowerTopic.contains('genetics')) {
      strategy =
          'Trace base-pairing, dominant vs. recessive inheritance, or genetic ratio rules carefully.';
    } else if (lowerTopic.contains('photosynthesis') ||
        lowerTopic.contains('respiration')) {
      strategy =
          'Track the key inputs, outputs, and where in the cell this metabolic stage takes place.';
    } else if (lowerTopic.contains('mechanic') ||
        lowerTopic.contains('energy') ||
        lowerTopic.contains('fluid')) {
      strategy =
          'Identify the governing physical law (F = ma, conservation of energy, or pressure) and verify units.';
    } else if (lowerTopic.contains('electro') ||
        lowerTopic.contains('optic') ||
        lowerTopic.contains('thermo')) {
      strategy =
          'Focus on the physical relationship connecting the given quantities and watch sign/unit conventions.';
    } else if (lowerSubj == 'history') {
      strategy =
          'Anchor this question to its historical period, key figures, and cause-and-effect timeline.';
    } else {
      strategy =
          'Focus on the core principles of ${question.topic} and eliminate choices that contradict the premise.';
    }

    final wrongIndices = <int>[
      for (var i = 0; i < question.options.length; i++)
        if (i != question.correctOptionIndex) i,
    ];
    if (wrongIndices.isEmpty) {
      return strategy;
    }
    final eliminated =
        question.options[wrongIndices[question.id.hashCode.abs() % wrongIndices.length]];
    return '$strategy\n\nClue: You can rule out "$eliminated".';
  }

  /// Background persistence chain for completed quizzes.
  /// Awaits all pending attempt/BKT writes first so SM-2 reviews merge onto
  /// fresh BKT data and XP replay sees every attempt.
  static Future<void> persistQuizCompletion({
    required String displaySubject,
    required int score,
    required String grade,
    required Map<String, ({int correct, int total, int hints})> topicSessionStats,
    required Map<String, String> topicSubjects,
    required String defaultSubject,
    List<Future<void>> pendingAttemptWrites = const [],
  }) async {
    if (pendingAttemptWrites.isNotEmpty) {
      try {
        await Future.wait(pendingAttemptWrites);
      } catch (e) {
        debugPrint('Background quiz persistence error (attempts): $e');
      }
    }

    try {
      final user = SupabaseService.instance.currentUser;
      if (user == null) {
        await GuestScoreService.saveGuestScore(
          subject: displaySubject,
          score: score,
          grade: grade,
        );
      } else {
        await GuestScoreService.saveUserScore(
          userId: user.id,
          subject: displaySubject,
          score: score,
          grade: grade,
        );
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
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<QuizQuestion> _questions;
  int _currentQuestionIndex = 0;
  int? _selectedOptionIndex;
  bool _isAnswered = false;
  int _correctCount = 0;
  final List<QuestionReviewItem> _reviewItems = [];

  // Adaptive question selection state
  late List<QuizQuestion> _pool;
  final Set<String> _servedQuestionIds = {};
  Map<String, double> _cachedMasteries = {};
  List<String> _recentAttemptIds = [];

  late int _targetTotalQuestions;

  // Countdown timer: 04:32 (272s) for 10-question quizzes; ~03:38 (218s) for 8-question diagnostics.
  Timer? _countdownTimer;
  int _secondsRemaining = 272;
  bool _isFinishing = false;
  bool _isInitializingQuestion = false;
  final List<Future<void>> _pendingAttemptWrites = [];

  // Per-question tracking for V2 question_attempts logging & SM-2 scheduling
  late final String _quizSessionId = 'quiz_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
  late final Stopwatch _questionStopwatch =
      widget.questionStopwatch ?? Stopwatch();
  bool _hintUsedForCurrentQuestion = false;
  final Map<String, ({int correct, int total, int hints})> _topicSessionStats = {};
  final Map<String, String> _topicSubjects = {};
  Map<String, TopicMastery> _preQuizMasteries = {};
  final Map<String, TopicMastery> _sessionMasteries = {};

  String get _displaySubject {
    if (widget.isDiagnostic) return 'Kickoff';
    final topic = widget.topic?.trim();
    if (topic != null && topic.isNotEmpty) {
      return '${widget.subject} — $topic';
    }
    return widget.subject;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialMasteries != null) {
      _preQuizMasteries = Map<String, TopicMastery>.from(widget.initialMasteries!);
    }
    if (widget.isDiagnostic) {
      _pool = widget.customPool ??
          QuizQuestionBank.buildDiagnosticPool(
            random: widget.diagnosticRandom ?? Random(),
          );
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
    } else if (widget.topic != null && widget.topic!.trim().isNotEmpty) {
      _pool = QuizQuestionBank.getQuestionsForTopic(
        subject: widget.subject,
        topic: widget.topic!,
      );
      _targetTotalQuestions = min(
        widget.targetQuestionCount ?? 10,
        _pool.length,
      );
    } else {
      _pool = QuizQuestionBank.getQuestionsForSubject(widget.subject);
      _targetTotalQuestions = min(
        widget.targetQuestionCount ?? 10,
        _pool.length,
      );
    }

    // Scale timer allowance derived from default per-question rate (272s / 10q)
    const int defaultTotalQuestions = 10;
    const int defaultTimerSeconds = 272;
    const perQuestionAllowance = defaultTimerSeconds / defaultTotalQuestions;
    _secondsRemaining = (_targetTotalQuestions * perQuestionAllowance).round();

    if (_pool.isEmpty) {
      _questions = [];
      return;
    }

    final isDiag = widget.isDiagnostic || widget.subject.toLowerCase().contains('diagnostic');

    if (widget.isAdaptive) {
      // Load local-first masteries and history BEFORE picking the first adaptive question.
      _questions = [];
      _isInitializingQuestion = true;
      _initAdaptiveQuizLocalFirst(isDiag);
    } else {
      _questions = _pool.take(_targetTotalQuestions).toList();
      _loadMasteriesAndHistory();
      _hintUsedForCurrentQuestion = false;
      _questionStopwatch
        ..reset()
        ..start();
      _startTimer();
    }
  }

  Future<void> _initAdaptiveQuizLocalFirst(bool isDiag) async {
    final userId = SupabaseService.instance.currentUser?.id;
    Map<String, TopicMastery> masteries = {};
    List<QuestionAttempt> attempts = [];

    try {
      masteries = await MasteryService.tracker.storage
          .loadTopicMasteries(userId)
          .timeout(const Duration(milliseconds: 50), onTimeout: () => {});
    } catch (_) {}

    if (widget.initialMasteries != null) {
      masteries = Map<String, TopicMastery>.from(masteries)
        ..addAll(widget.initialMasteries!);
    }

    try {
      attempts = await AttemptSyncService.logger
          .getAttempts(userId: userId)
          .timeout(const Duration(milliseconds: 50),
              onTimeout: () => <QuestionAttempt>[]);
    } catch (_) {}

    if (!mounted) return;

    final cachedMasteries = masteries.map(
      (k, v) => MapEntry(TopicMastery.topicKey(v.subject, v.topic), v.mastery),
    );
    final recentAttemptIds = attempts.map((a) => a.questionId).toList();

    final firstQ = QuestionSelector.pickNextQuestion(
          availablePool: _pool,
          servedInCurrentQuiz: _servedQuestionIds,
          topicMasteries: cachedMasteries,
          recentAttemptIds: recentAttemptIds,
          isDiagnostic: isDiag,
        ) ??
        _pool.first;

    setState(() {
      _preQuizMasteries = Map<String, TopicMastery>.from(masteries);
      _cachedMasteries = cachedMasteries;
      _recentAttemptIds = recentAttemptIds;
      _questions = [firstQ];
      _servedQuestionIds.add(firstQ.id);
      _isInitializingQuestion = false;
    });

    _hintUsedForCurrentQuestion = false;
    _questionStopwatch
      ..reset()
      ..start();
    _startTimer();
  }

  Future<void> _loadMasteriesAndHistory() async {
    try {
      final userId = SupabaseService.instance.currentUser?.id;
      var masteries =
          await MasteryService.tracker.storage.loadTopicMasteries(userId);
      if (widget.initialMasteries != null) {
        masteries = Map<String, TopicMastery>.from(masteries)
          ..addAll(widget.initialMasteries!);
      }
      final attempts = await AttemptSyncService.logger.getAttempts(userId: userId);
      if (!mounted) return;
      setState(() {
        if (_preQuizMasteries.isEmpty) {
          _preQuizMasteries = Map<String, TopicMastery>.from(masteries);
        }
        _cachedMasteries = masteries.map(
          (k, v) => MapEntry(TopicMastery.topicKey(v.subject, v.topic), v.mastery),
        );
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

    // Update in-memory session mastery immediately (with real timeTakenMs for fast-guess parity)
    final key = TopicMastery.topicKey(question.subject, question.topic);
    final model = MasteryService.tracker.model;
    final existingEntry = _sessionMasteries[key] ?? _preQuizMasteries[key];
    final priorMastery = existingEntry?.mastery ?? model.params.pInit;
    final nextMastery = model.updateMastery(
      priorMastery,
      correct: isCorrect,
      hintUsed: hintUsed,
      timeTakenMs: timeTakenMs,
    );
    _sessionMasteries[key] = (existingEntry ??
            TopicMastery(
              userId: SupabaseService.instance.currentUser?.id,
              subject: question.subject,
              topic: question.topic,
              mastery: nextMastery,
              updatedAt: DateTime.now().toUtc(),
            ))
        .copyWith(
      userId: SupabaseService.instance.currentUser?.id,
      mastery: nextMastery,
      updatedAt: DateTime.now().toUtc(),
    );

    // Log per-question attempt and update BKT mastery immediately; tracked for ordered finish
    final attemptWrite = AttemptSyncService.logger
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
        .then<void>((attempt) async {
      await MasteryService.tracker.recordAttempt(attempt);
    }).catchError((Object e) {
      debugPrint('Background attempt/BKT persistence error: $e');
    });
    _pendingAttemptWrites.add(attemptWrite);
  }

  void _showOwlHintDialog() {
    _hintUsedForCurrentQuestion = true;
    final question = _questions[_currentQuestionIndex];
    final difficultyLabel = question.difficulty == 1
        ? 'Easy'
        : (question.difficulty == 2 ? 'Medium' : 'Hard');
    final hintText = QuizScreen.buildHintForQuestion(question);
    showDialog(
      context: context,
      builder: (dialogContext) {
        final c = dialogContext.colors;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: BorderSide(color: c.border, width: AppBorders.hairline),
          ),
          title: Row(
            children: [
              Image.asset(
                AppAssets.owlThinking,
                width: 36,
                height: 36,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(Icons.school, color: c.amber),
              ),
              const SizedBox(width: 10),
              Text(
                'Ollie\'s hint',
                style: dialogContext.textStyles.titleLarge?.copyWith(
                  fontSize: 18,
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            'Topic: ${question.topic}, $difficultyLabel\n\n$hintText',
            style: dialogContext.textStyles.bodyLarge?.copyWith(
              fontSize: 14,
              color: c.textPrimary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Got it!'),
            ),
          ],
        );
      },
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

  Future<void> _confirmAndLeaveQuiz() async {
    final shouldLeave = await showStudyConfirmDialog(
      context,
      title: 'Leave Quiz?',
      message: 'Leave the quiz? Your progress on this attempt will be lost.',
      confirmLabel: 'Leave',
      cancelLabel: 'Stay',
      isDestructive: true,
    );

    if (shouldLeave && mounted) {
      _countdownTimer?.cancel();
      setState(() => _isFinishing = true);
      Navigator.pop(context);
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

    final displaySubject =
        widget.isDiagnostic ? 'Diagnostic' : _displaySubject;

    // Partition topics mutually exclusively into Strengths vs Focus by majority correct
    final strongTopics = <String>[];
    final focusTopics = <String>[];
    for (final entry in _topicSessionStats.entries) {
      final stats = entry.value;
      if (stats.total > 0 && stats.correct * 2 > stats.total) {
        strongTopics.add(entry.key);
      } else {
        focusTopics.add(entry.key);
      }
    }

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
          subject: widget.isDiagnostic ? 'Diagnostic' : widget.subject,
          topic: widget.topic,
          score: score,
          grade: grade,
          strongTopics: strongTopics,
          focusTopics: focusTopics,
          reviewItems: _reviewItems,
          isDiagnostic: widget.isDiagnostic,
          subjectMasteries: subjectMasteries,
          masteryMovements: masteryMovements,
        ),
      ),
    );

    // Run persistence chain in background without awaiting before navigation
    unawaited(QuizScreen.persistQuizCompletion(
      displaySubject: displaySubject,
      score: score,
      grade: grade,
      topicSessionStats: Map.from(_topicSessionStats),
      topicSubjects: Map.from(_topicSubjects),
      defaultSubject: widget.subject,
      pendingAttemptWrites: List<Future<void>>.from(_pendingAttemptWrites),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyles = context.textStyles;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (_isInitializingQuestion) {
      return Scaffold(
        backgroundColor: c.scaffoldBackground,
        body: const SizedBox.shrink(),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: c.scaffoldBackground,
        appBar: AppBar(
          leading: IconButton(
            key: const Key('empty_pool_back_button'),
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: c.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            '$_displaySubject Quiz',
            style: textStyles.titleLarge?.copyWith(color: c.textPrimary),
          ),
        ),
        body: Center(
          child: Text(
            'No questions available.',
            style: textStyles.bodyLarge?.copyWith(color: c.textSecondary),
          ),
        ),
      );
    }

    final question = _questions[_currentQuestionIndex];
    final totalDisplay =
        widget.isAdaptive ? _targetTotalQuestions : _questions.length;
    final progress = (_currentQuestionIndex + 1) / totalDisplay;
    final isLastQuestion = (_currentQuestionIndex + 1 == totalDisplay);

    return PopScope(
      canPop: _isFinishing,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _confirmAndLeaveQuiz();
        }
      },
      child: Scaffold(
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
                // Top Back button & Owl Mascot
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Leave quiz',
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadii.chip),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _confirmAndLeaveQuiz();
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
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_back,
                                  size: 16,
                                  color: c.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _displaySubject,
                                  style: textStyles.bodySmall?.copyWith(
                                    fontSize: 14,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Chat with Ollie',
                      excludeSemantics: true,
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const OwlChatScreen(),
                              ),
                            );
                          },
                          child: SizedBox(
                            width: AppSizes.touchTargetAndroid,
                            height: AppSizes.touchTargetAndroid,
                            child: Image.asset(
                              AppAssets.owlSitting,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(Icons.school, color: c.amberDark),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sm),

                // Title
                Text(
                  '$_displaySubject Quiz',
                  style: textStyles.titleLarge?.copyWith(
                    fontSize: 22,
                    color: c.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                // Progress details & Countdown Timer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Question ${_currentQuestionIndex + 1} of $totalDisplay',
                      style: AppTextStyles.tabular(
                        textStyles.bodySmall!.copyWith(color: c.textSecondary),
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: _secondsRemaining <= 30 ? c.error : c.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTimer(_secondsRemaining),
                          style: AppTextStyles.tabular(
                            textStyles.bodySmall!.copyWith(
                              fontWeight: FontWeight.w600,
                              color: _secondsRemaining <= 30
                                  ? c.error
                                  : c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Progress Bar
                StudyLinearProgress(
                  value: progress,
                  fillColor: c.amber,
                ),

                const SizedBox(height: 20),

                // Question Card
                StudyCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StudyBadge(label: question.topic),
                      const SizedBox(height: 10),
                      Text(
                        question.questionText,
                        style: textStyles.titleMedium?.copyWith(
                          fontSize: 17,
                          color: c.textPrimary,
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

                  Color bgColor = c.surface;
                  Color borderColor = c.border;
                  Color textColor = c.textPrimary;
                  Widget? trailingIcon;

                  if (_isAnswered) {
                    if (isCorrectOption) {
                      bgColor = c.emeraldTint;
                      borderColor = c.emeraldUi;
                      textColor = c.textPrimary;
                      trailingIcon = ExcludeSemantics(
                        child: Icon(Icons.check_circle, color: c.emeraldUi, size: 20),
                      );
                    } else if (isSelected) {
                      bgColor = c.errorTint;
                      borderColor = c.errorText;
                      textColor = c.errorText;
                      trailingIcon = ExcludeSemantics(
                        child: Icon(Icons.cancel, color: c.errorText, size: 20),
                      );
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: 'Option ${String.fromCharCode(65 + index)}: ${question.options[index]}',
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: Key('quiz_option_$index'),
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _onOptionTapped(index);
                          },
                          child: AnimatedContainer(
                          duration: disableAnimations
                              ? Duration.zero
                              : AppDurations.stateTransition,
                          curve: Curves.easeOut,
                          width: double.infinity,
                          constraints: const BoxConstraints(
                            minHeight: AppSizes.touchTargetAndroid,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: AppSpacing.md,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(
                              color: borderColor,
                              width: (_isAnswered && (isCorrectOption || isSelected))
                                  ? AppBorders.focus
                                  : AppBorders.hairline,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  question.options[index],
                                  style: textStyles.bodyLarge?.copyWith(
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
                    ),
                  );
                }),

                // Correct/Wrong Explanation Banner (Figma frame 33)
                if (_isAnswered) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: (_selectedOptionIndex == question.correctOptionIndex)
                          ? c.emeraldTint
                          : c.errorTint,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(
                        color: (_selectedOptionIndex == question.correctOptionIndex)
                            ? c.emerald.withOpacity(0.4)
                            : c.error.withOpacity(0.4),
                        width: AppBorders.hairline,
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
                                  ? c.emeraldText
                                  : c.error,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              (_selectedOptionIndex == question.correctOptionIndex)
                                  ? 'Correct!'
                                  : 'Incorrect',
                              style: textStyles.bodySmall?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: (_selectedOptionIndex == question.correctOptionIndex)
                                    ? c.emeraldText
                                    : c.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          question.explanation,
                          style: textStyles.bodySmall?.copyWith(
                            color: c.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Next question / Finish button (no arrow on button)
                SizedBox(
                  width: double.infinity,
                  height: AppSizes.buttonMinHeight,
                  child: Semantics(
                    button: true,
                    label: isLastQuestion ? 'Finish quiz' : 'Next question',
                    excludeSemantics: true,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isAnswered
                            ? (context.isDark ? c.amber : AppColors.navy)
                            : c.border,
                        foregroundColor: _isAnswered
                            ? (context.isDark ? c.onAmber : AppColors.textLight)
                            : c.textSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.cta),
                        ),
                        elevation: 0,
                        minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
                      ),
                      onPressed: _isAnswered ? _handleNext : null,
                      child: Text(
                        isLastQuestion ? 'Finish quiz' : 'Next question',
                        style: textStyles.labelLarge?.copyWith(
                          color: _isAnswered
                              ? (context.isDark ? c.onAmber : AppColors.textLight)
                              : c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Ask Owl for a Hint
                SizedBox(
                  width: double.infinity,
                  height: AppSizes.buttonMinHeight,
                  child: Semantics(
                    button: true,
                    label: 'Ask Ollie for a hint',
                    excludeSemantics: true,
                    child: OutlinedButton(
                      key: const Key('quiz_hint_button'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _isAnswered
                            ? c.surfaceMuted
                            : (context.isDark ? c.surface : c.amberTint),
                        side: BorderSide(
                          color: _isAnswered
                              ? c.border
                              : c.amber.withOpacity(0.45),
                          width: AppBorders.hairline,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.cta),
                        ),
                        minimumSize: const Size.fromHeight(AppSizes.buttonMinHeight),
                      ),
                      onPressed: _isAnswered ? null : _showOwlHintDialog,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: _isAnswered ? c.textSecondary : c.amberDark,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Ask Ollie for a hint',
                              overflow: TextOverflow.ellipsis,
                              style: textStyles.labelLarge?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _isAnswered ? c.textSecondary : c.textPrimary,
                              ),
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
      ),
    );
  }
}
