import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/data/quiz_questions.dart';
import 'package:study_nest/ml/bkt_mastery.dart';
import 'package:study_nest/ml/mastery_store.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/ml/question_selector.dart';
import 'package:study_nest/models/quiz_question.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/services/attempt_sync_service.dart';
import 'package:study_nest/services/guest_score_service.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/streak_service.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/services/xp_service.dart';
import 'package:study_nest/theme/app_theme.dart';

class _NoopRemoteSink implements MasteryRemoteSink {
  @override
  bool get isReady => false;

  @override
  Future<List<TopicMastery>> fetchTopicMasteries(String userId) async =>
      const [];

  @override
  Future<void> upsertTopicMasteries(List<Map<String, dynamic>> rows) async {}
}

class _MockSupabaseClient implements SupabaseClient {
  final Map<String, List<Map<String, dynamic>>> tables;

  _MockSupabaseClient({required this.tables});

  @override
  SupabaseQueryBuilder from(String table) => _MockTableBuilder(table, tables);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockTableBuilder implements SupabaseQueryBuilder {
  final String table;
  final Map<String, List<Map<String, dynamic>>> tables;

  _MockTableBuilder(this.table, this.tables);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) {
    return _MockFilterBuilder(
      (tables[table] ?? const [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }

  @override
  PostgrestFilterBuilder insert(dynamic values, {bool defaultToNull = true}) {
    final list = tables.putIfAbsent(table, () => []);
    if (values is List) {
      list.addAll(values.map((e) => Map<String, dynamic>.from(e as Map)));
    } else if (values is Map) {
      list.add(Map<String, dynamic>.from(values));
    }
    return _MockFilterBuilder(const []);
  }

  @override
  PostgrestFilterBuilder upsert(
    dynamic values, {
    String? onConflict,
    bool ignoreDuplicates = false,
    bool defaultToNull = true,
  }) {
    final list = tables.putIfAbsent(table, () => []);
    if (values is List) {
      list.addAll(values.map((e) => Map<String, dynamic>.from(e as Map)));
    } else if (values is Map) {
      list.add(Map<String, dynamic>.from(values));
    }
    return _MockFilterBuilder(const []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockFilterBuilder
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>> data;
  _MockFilterBuilder(this.data);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(
    String column,
    Object value,
  ) =>
      _MockFilterBuilder(data.where((r) => r[column] == value).toList());

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = true,
    bool nullsFirst = false,
    String? referencedTable,
  }) =>
      _MockFilterBuilder(data);

  @override
  Future<R> then<R>(
    FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {
    Function? onError,
  }) =>
      Future.value(data).then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(
    Function onError, {
    bool Function(Object error)? test,
  }) =>
      Future.value(data).catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() => Stream.value(data);

  @override
  Future<List<Map<String, dynamic>>> timeout(
    Duration timeLimit, {
    FutureOr<List<Map<String, dynamic>>> Function()? onTimeout,
  }) =>
      Future.value(data).timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(
    FutureOr<void> Function() action,
  ) =>
      Future.value(data).whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User _makeUser(String id) => User(
      id: id,
      email: 'student@example.com',
      appMetadata: const {},
      userMetadata: const {'display_name': 'Student'},
      aud: 'authenticated',
      createdAt: '2026-12-01',
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = true;
  });

  tearDown(() {
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = null;
  });

  group('Item 1 — recordTopicReview merge-only & finish-chain ordering', () {
    test(
      'recordTopicReview never creates a 0.3 entry for unknown topics and never clobbers BKT mastery',
      () async {
        final storage = InMemoryMasteryStorage();
        final tracker = MasteryTracker(
          storage: storage,
          remoteSink: _NoopRemoteSink(),
          isOnline: () async => false,
          getCurrentUserId: () => null,
        );

        // No existing mastery -> returns null and writes nothing
        final skipped = await tracker.recordTopicReview(
          subject: 'Calculus',
          topic: 'Derivatives',
          correctCount: 2,
          totalCount: 3,
        );
        expect(skipped, isNull);
        expect(await storage.loadTopicMasteries(null), isEmpty);

        // Record two real attempts so BKT mastery climbs well above 0.3
        final t0 = DateTime.utc(2026, 12, 6, 9, 0);
        await tracker.recordAttempt(
          QuestionAttempt(
            id: 'a1',
            questionId: 'calc_1',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: t0,
          ),
        );
        final afterBkt = await tracker.recordAttempt(
          QuestionAttempt(
            id: 'a2',
            questionId: 'calc_2',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(seconds: 10)),
          ),
        );
        expect(afterBkt.mastery, greaterThan(0.7));

        // Now apply review -> SM-2 updates, BKT mastery stays byte-identical
        final reviewed = await tracker.recordTopicReview(
          subject: 'Calculus',
          topic: 'Derivatives',
          correctCount: 2,
          totalCount: 2,
          reviewedAt: t0.add(const Duration(minutes: 1)),
        );
        expect(reviewed, isNotNull);
        expect(reviewed!.mastery, equals(afterBkt.mastery));
        expect(reviewed.intervalDays, 1);
        expect(reviewed.nextReviewAt, isNotNull);
      },
    );

    test(
      'persistQuizCompletion awaits delayed attempt/BKT writes BEFORE recordTopicReview',
      () async {
        final completer = Completer<void>();
        final delayedAttemptWrite = completer.future.then((_) async {
          final attempt = await AttemptSyncService.logger.logAttempt(
            questionId: 'calc_1',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
          );
          await MasteryService.tracker.recordAttempt(attempt);
        });

        final finishFuture = QuizScreen.persistQuizCompletion(
          displaySubject: 'Calculus',
          score: 100,
          grade: 'Grade A',
          topicSessionStats: {
            'Derivatives': (correct: 1, total: 1, hints: 0),
          },
          topicSubjects: {'Derivatives': 'Calculus'},
          defaultSubject: 'Calculus',
          pendingAttemptWrites: [delayedAttemptWrite],
        );

        // Complete the delayed attempt after a microtask yield
        Future<void>.delayed(
          const Duration(milliseconds: 20),
          completer.complete,
        );
        await finishFuture;

        final masteries = await MasteryService.tracker.getMasteries();
        final entry =
            masteries[TopicMastery.topicKey('Calculus', 'Derivatives')];
        expect(entry, isNotNull);
        expect(entry!.mastery, greaterThan(0.5)); // Not clobbered back to 0.3
        expect(entry.nextReviewAt, isNotNull); // Review merged onto BKT entry
      },
    );
  });

  group('Item 2 — Rebuild preserves SM-2 scheduling fields', () {
    test(
      'rebuildFromAttempts and loadOrRebuildMasteries preserve ease, intervalDays, repetitions, and nextReviewAt',
      () async {
        final t0 = DateTime.utc(2026, 12, 1, 10, 0);
        final dueDate = DateTime.utc(2026, 12, 10, 10, 0);
        final key = TopicMastery.topicKey('Calculus', 'Derivatives');

        // Seed existing local mastery WITH custom SM-2 schedule
        await MasteryService.tracker.storage.saveTopicMasteries(null, {
          key: TopicMastery(
            subject: 'Calculus',
            topic: 'Derivatives',
            mastery: 0.30, // outdated mastery to prove BKT still recomputes
            updatedAt: t0,
            ease: 2.75,
            intervalDays: 6,
            repetitions: 2,
            nextReviewAt: dueDate,
          ),
        });

        // Save attempts so BKT mastery changes while SM-2 schedule must stay intact
        await AttemptSyncService.logger.storage.saveGuestAttempts([
          QuestionAttempt(
            id: 'att-rebuild-1',
            questionId: 'calc_1',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 1)),
          ),
          QuestionAttempt(
            id: 'att-rebuild-2',
            questionId: 'calc_2',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 2)),
          ),
          QuestionAttempt(
            id: 'att-rebuild-3',
            questionId: 'bio_1',
            subject: 'Biology',
            topic: 'Cell Structure',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 3)),
          ),
        ]);

        final attempts = await AttemptSyncService.logger.getAttempts();
        final rebuilt = await MasteryService.tracker.rebuildFromAttempts(attempts);

        final deriv = rebuilt[key]!;
        expect(deriv.mastery, greaterThan(0.7));
        expect(deriv.ease, 2.75);
        expect(deriv.intervalDays, 6);
        expect(deriv.repetitions, 2);
        expect(deriv.nextReviewAt, dueDate);

        final cell = rebuilt[TopicMastery.topicKey('Biology', 'Cell Structure')]!;
        expect(cell.ease, 2.5);
        expect(cell.intervalDays, 0);
        expect(cell.repetitions, 0);
        expect(cell.nextReviewAt, isNull);
      },
    );
  });

  group('Item 3 — Session BKT update passes real timeTakenMs', () {
    testWidgets(
      'fast answer (< 1200ms) applies identical fast-guess boost on session Results display and persisted tracker',
      (tester) async {
        final q = QuizQuestionBank.calculusQuestions.first;
        const model = BktModel();
        final preQuiz = TopicMastery(
          subject: 'Calculus',
          topic: 'Derivatives',
          mastery: model.params.pInit,
          updatedAt: DateTime(2026, 12, 1),
        );
        final key = TopicMastery.topicKey('Calculus', 'Derivatives');
        await MasteryService.tracker.storage
            .saveTopicMasteries(null, {key: preQuiz});

        final deterministicStopwatch = _FixedStopwatch(450);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: QuizScreen(
              subject: 'Calculus',
              isAdaptive: false,
              customPool: [q],
              targetQuestionCount: 1,
              initialMasteries: {key: preQuiz},
              questionStopwatch: deterministicStopwatch,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap correct answer quickly (< 1200ms elapsed via injected stopwatch)
        await tester.tap(find.text('2x'));
        await tester.pumpAndSettle();

        final finishBtn = find.text('Finish quiz');
        await tester.ensureVisible(finishBtn);
        await tester.tap(finishBtn);
        await tester.pumpAndSettle();

        final results =
            tester.widget<QuizResultsScreen>(find.byType(QuizResultsScreen));
        final displayedMovement = results.masteryMovements!.first;

        final attempts = await AttemptSyncService.logger.getAttempts();
        expect(attempts.length, 1);
        expect(attempts.first.timeTakenMs, greaterThan(0));
        expect(attempts.first.timeTakenMs, lessThan(BktParams.fastGuessThresholdMs));

        final masteries = await MasteryService.tracker.getMasteries();
        final persisted = masteries[key]!;
        final persistedPct = (persisted.mastery * 100).round();

        final withFastBoost = model.updateMastery(
          model.params.pInit,
          correct: true,
          timeTakenMs: attempts.first.timeTakenMs,
        );
        final withoutFastBoost = model.updateMastery(
          model.params.pInit,
          correct: true,
          timeTakenMs: 3000,
        );
        expect(withFastBoost, isNot(equals(withoutFastBoost)));
        expect(displayedMovement.afterPct, equals(persistedPct));
        expect(displayedMovement.afterPct, equals((withFastBoost * 100).round()));
      },
    );
  });

  group('Item 4 — Selector mastery lookup keyed by subject + topic', () {
    test(
      'same-named topics across Calculus and Physics use independent subject-qualified masteries',
      () {
        const calcEasy = QuizQuestion(
          id: 'c_vec_1',
          subject: 'Calculus',
          topic: 'Vectors',
          questionText: 'Easy calc vectors',
          options: ['A', 'B', 'C', 'D'],
          correctOptionIndex: 0,
          explanation: 'Exp',
          difficulty: 1,
        );
        const calcHard = QuizQuestion(
          id: 'c_vec_3',
          subject: 'Calculus',
          topic: 'Vectors',
          questionText: 'Hard calc vectors',
          options: ['A', 'B', 'C', 'D'],
          correctOptionIndex: 0,
          explanation: 'Exp',
          difficulty: 3,
        );
        const physEasy = QuizQuestion(
          id: 'p_vec_1',
          subject: 'Physics',
          topic: 'Vectors',
          questionText: 'Easy phys vectors',
          options: ['A', 'B', 'C', 'D'],
          correctOptionIndex: 0,
          explanation: 'Exp',
          difficulty: 1,
        );
        const physHard = QuizQuestion(
          id: 'p_vec_3',
          subject: 'Physics',
          topic: 'Vectors',
          questionText: 'Hard phys vectors',
          options: ['A', 'B', 'C', 'D'],
          correctOptionIndex: 0,
          explanation: 'Exp',
          difficulty: 3,
        );

        final masteries = {
          TopicMastery.topicKey('Calculus', 'Vectors'): 0.10,
          TopicMastery.topicKey('Physics', 'Vectors'): 0.90,
        };

        final calcPick = QuestionSelector.pickNextQuestion(
          availablePool: const [calcEasy, calcHard],
          servedInCurrentQuiz: const {},
          topicMasteries: masteries,
        );
        final physPick = QuestionSelector.pickNextQuestion(
          availablePool: const [physEasy, physHard],
          servedInCurrentQuiz: const {},
          topicMasteries: masteries,
        );

        expect(calcPick?.id, 'c_vec_1'); // Easy picked for low Calculus mastery
        expect(physPick?.id, 'p_vec_3'); // Hard picked for high Physics mastery
      },
    );
  });

  group('Item 5 — First adaptive question uses loaded masteries', () {
    testWidgets(
      'QuizScreen awaits local mastery before picking Q1 (high mastery selects Hard first)',
      (tester) async {
        const qEasy = QuizQuestion(
          id: 'adaptive_q1_easy',
          subject: 'Calculus',
          topic: 'Derivatives',
          questionText: 'Easy adaptive question',
          options: ['A', 'B', 'C', 'D'],
          correctOptionIndex: 0,
          explanation: 'Exp',
          difficulty: 1,
        );
        const qHard = QuizQuestion(
          id: 'adaptive_q1_hard',
          subject: 'Calculus',
          topic: 'Derivatives',
          questionText: 'Hard adaptive question',
          options: ['A', 'B', 'C', 'D'],
          correctOptionIndex: 0,
          explanation: 'Exp',
          difficulty: 3,
        );

        // Seed high local mastery (0.90) for Calculus::Derivatives
        await MasteryService.tracker.storage.saveTopicMasteries(null, {
          TopicMastery.topicKey('Calculus', 'Derivatives'): TopicMastery(
            subject: 'Calculus',
            topic: 'Derivatives',
            mastery: 0.90,
            updatedAt: DateTime.now().toUtc(),
          ),
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuizScreen(
              subject: 'Calculus',
              isAdaptive: true,
              customPool: [qEasy, qHard],
              targetQuestionCount: 2,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // High mastery (0.90) must choose Hard on Q1 (default 0.30 would choose Easy)
        expect(find.text('Hard adaptive question'), findsOneWidget);
        expect(find.text('Easy adaptive question'), findsNothing);
      },
    );
  });

  group('Item 6 — Daily goal counts finished quizzes, not question attempts', () {
    test(
      'one finished 10-question quiz counts as 1 toward todayQuizzesCompleted (not 10)',
      () async {
        final now = DateTime.now();
        await GuestScoreService.saveGuestScore(
          subject: 'Calculus',
          score: 80,
          grade: 'Grade B',
        );

        for (var i = 0; i < 10; i++) {
          await AttemptSyncService.logger.logAttempt(
            questionId: 'calc_$i',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: i < 8,
            timeTakenMs: 2500,
            hintUsed: false,
            quizId: 'quiz_10_qs',
            difficulty: 1,
          );
        }

        final streakData = await StreakService.getCurrentStreakData(now);
        expect(streakData.todayQuizzesCompleted, 1);
      },
    );

    testWidgets(
      'ProfileScreen renders 1 of 1 quizzes done today despite 10 logged attempts',
      (tester) async {
        await GuestScoreService.saveGuestScore(
          subject: 'Calculus',
          score: 80,
          grade: 'Grade B',
        );

        for (var i = 0; i < 10; i++) {
          await AttemptSyncService.logger.logAttempt(
            questionId: 'prof_calc_$i',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: i < 8,
            timeTakenMs: 2500,
            hintUsed: false,
            quizId: 'quiz_prof_10',
            difficulty: 1,
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('1 of 1 quizzes done today'), findsOneWidget);
        expect(find.textContaining('11 of 1'), findsNothing);
        expect(find.textContaining('10 of 1'), findsNothing);
      },
    );
  });

  group('Item 7 — Dead-code cleanup, toSupabaseRow columns, and quiz_id grouping',
      () {
    test('QuestionAttempt.toSupabaseRow includes quiz_id and difficulty', () {
      final attempt = QuestionAttempt(
        id: 'att-1',
        userId: 'u-1',
        questionId: 'calc_2',
        subject: 'Calculus',
        topic: 'Limits',
        correct: true,
        timeTakenMs: 2400,
        hintUsed: false,
        answeredAt: DateTime.utc(2026, 12, 6, 9, 0),
        quizId: 'quiz_abc',
        difficulty: 2,
      );

      final row = attempt.toSupabaseRow('u-1');
      expect(row['quiz_id'], 'quiz_abc');
      expect(row['difficulty'], 2);
    });

    test(
      'XpService.groupAttemptsIntoQuizzes prefers exact quizId and falls back to 5-min heuristic only when quizId is null',
      () {
        final t0 = DateTime.utc(2026, 12, 6, 8, 0);
        final attempts = [
          // Same quizId across different subjects and >5 minutes apart -> 1 group
          QuestionAttempt(
            id: '1',
            questionId: 'c1',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 1000,
            hintUsed: false,
            answeredAt: t0,
            quizId: 'diag_1',
          ),
          QuestionAttempt(
            id: '2',
            questionId: 'b1',
            subject: 'Biology',
            topic: 'Genetics',
            correct: true,
            timeTakenMs: 1000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 12)),
            quizId: 'diag_1',
          ),
          // Distinct quizId seconds apart on same subject -> separate group
          QuestionAttempt(
            id: '3',
            questionId: 'c2',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: true,
            timeTakenMs: 1000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 12, seconds: 5)),
            quizId: 'calc_run_2',
          ),
          // Legacy attempts with null quizId -> 5-min same-subject fallback
          QuestionAttempt(
            id: '4',
            questionId: 'p1',
            subject: 'Physics',
            topic: 'Mechanics',
            correct: true,
            timeTakenMs: 1000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 20)),
          ),
          QuestionAttempt(
            id: '5',
            questionId: 'p2',
            subject: 'Physics',
            topic: 'Energy',
            correct: true,
            timeTakenMs: 1000,
            hintUsed: false,
            answeredAt: t0.add(const Duration(minutes: 21)),
          ),
        ];

        final groups = XpService.groupAttemptsIntoQuizzes(attempts);
        expect(groups.length, 3);
        expect(groups[0].map((a) => a.id), ['1', '2']);
        expect(groups[1].map((a) => a.id), ['3']);
        expect(groups[2].map((a) => a.id), ['4', '5']);
      },
    );
  });

  group('Item 8 — Signed-in quiz finish writes directly to user account', () {
    test(
      'signed-in persistQuizCompletion saves directly under user_quiz_scores_<uid> and never writes guest_quiz_scores',
      () async {
        const uid = 'signed-in-user-1';
        final tables = <String, List<Map<String, dynamic>>>{
          'quiz_scores': [],
          'topic_mastery': [],
          'profiles': [],
        };
        SupabaseService.instance.mockClient = _MockSupabaseClient(tables: tables);
        SupabaseService.instance.mockCurrentUser = _makeUser(uid);
        SupabaseService.instance.initializedForTesting = true;

        final attempt = await AttemptSyncService.logger.logAttempt(
          questionId: 'calc_1',
          subject: 'Calculus',
          topic: 'Derivatives',
          correct: true,
          timeTakenMs: 2500,
          hintUsed: false,
          userIdOverride: uid,
        );
        await MasteryService.tracker.recordAttempt(attempt, userIdOverride: uid);

        await QuizScreen.persistQuizCompletion(
          displaySubject: 'Calculus — Derivatives',
          score: 90,
          grade: 'Grade A',
          topicSessionStats: {
            'Derivatives': (correct: 1, total: 1, hints: 0),
          },
          topicSubjects: {'Derivatives': 'Calculus'},
          defaultSubject: 'Calculus',
        );

        // Guest store must remain empty
        expect(await GuestScoreService.getGuestScores(), isEmpty);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.containsKey('guest_quiz_scores'), isFalse);

        // User store and Supabase quiz_scores must contain the score
        final userScores = await GuestScoreService.getScoresForUser(userId: uid);
        expect(userScores.length, 1);
        expect(userScores.first['subject'], 'Calculus — Derivatives');
        expect(userScores.first['score'], 90);
        expect(tables['quiz_scores']!.length, 1);
        expect(tables['quiz_scores']!.first['user_id'], uid);
      },
    );
  });
}

class _FixedStopwatch implements Stopwatch {
  final int _elapsedMs;
  bool _running = false;
  bool _hasElapsed = false;

  _FixedStopwatch(this._elapsedMs);

  @override
  Duration get elapsed => Duration(milliseconds: elapsedMilliseconds);

  @override
  int get elapsedMilliseconds => _hasElapsed ? _elapsedMs : 0;

  @override
  int get elapsedTicks => elapsedMilliseconds;

  @override
  int get elapsedMicroseconds => elapsedMilliseconds * 1000;

  @override
  int get frequency => 1000000;

  @override
  bool get isRunning => _running;

  @override
  void reset() {
    _hasElapsed = false;
  }

  @override
  void start() {
    _running = true;
    _hasElapsed = true;
  }

  @override
  void stop() {
    _running = false;
  }
}
