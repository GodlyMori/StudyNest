import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/data/quiz_questions.dart';
import 'package:study_nest/ml/bkt_mastery.dart';
import 'package:study_nest/models/question_review_item.dart';
import 'package:study_nest/models/quiz_question.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/quiz/custom_quiz_screen.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/screens/quiz/quiz_review_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/screens/quiz/topics_quizzes_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  tearDown(() {
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  group('Item 1 — Topics screen derives real bank rows and wiring', () {
    testWidgets(
      'TopicsQuizzesScreen shows real bank counts/topics, drops Chemistry/Matrices, displays real mastery, and opens real subject/topic quiz',
      (tester) async {
        await MasteryService.updateCache({
          TopicMastery.topicKey('Calculus', 'Derivatives'): TopicMastery(
            subject: 'Calculus',
            topic: 'Derivatives',
            mastery: 0.74,
            updatedAt: DateTime.now().toUtc(),
          ),
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TopicsQuizzesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Zero-question subjects removed (no Chemistry, no Linear Algebra Matrices)
        expect(find.textContaining('Chemistry'), findsNothing);
        expect(find.textContaining('Linear Algebra'), findsNothing);
        expect(find.textContaining('Matrices'), findsNothing);

        // Real bank counts and real/neutral masteries
        expect(find.text('Calculus — Derivatives'), findsOneWidget);
        expect(find.text('12 Qs • Medium • Mastery: 74%'), findsOneWidget);

        final integralsCount = QuizQuestionBank.getQuestionsForTopic(
          subject: 'Calculus',
          topic: 'Integrals',
        ).length;
        expect(find.text('Calculus — Integrals'), findsOneWidget);
        expect(
          find.textContaining('$integralsCount Qs'),
          findsWidgets,
        );
        expect(find.textContaining('Mastery: —'), findsWidgets);

        // Tap Calculus — Derivatives -> launches QuizScreen scoped to Calculus Derivatives
        final derivRow =
            find.byKey(const Key('topic_quiz_row_Calculus_Derivatives'));
        await tester.ensureVisible(derivRow);
        await tester.tap(derivRow);
        await tester.pumpAndSettle();

        final quizWidget = tester.widget<QuizScreen>(find.byType(QuizScreen));
        expect(quizWidget.subject, 'Calculus');
        expect(quizWidget.topic, 'Derivatives');
        expect(find.text('Calculus — Derivatives Quiz'), findsOneWidget);
        expect(find.text('Question 1 of 10'), findsOneWidget);

        // Shown question text must belong to Calculus/Derivatives in the bank
        final derivTexts = QuizQuestionBank.getQuestionsForTopic(
          subject: 'Calculus',
          topic: 'Derivatives',
        ).map((q) => q.questionText).toSet();
        final shownMatch = derivTexts.any(
          (qText) => find.text(qText).evaluate().isNotEmpty,
        );
        expect(shownMatch, isTrue);
      },
    );

    test('getQuestionsForSubject returns empty for unknown/zero-question subjects instead of Physics/Calculus',
        () {
      expect(QuizQuestionBank.getQuestionsForSubject('Chemistry'), isEmpty);
      expect(
        QuizQuestionBank.getQuestionsForSubject('Linear Algebra — Matrices'),
        isEmpty,
      );
      expect(QuizQuestionBank.getQuestionsForSubject('Unknown'), isEmpty);
    });
  });

  group('Item 2 — Custom-quiz topic chips actually narrow the pool', () {
    testWidgets(
      'tapping a single topic while All Topics is active narrows the pool and served quiz only contains that topic',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CustomQuizScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Initially Calculus has all 25 Qs
        expect(find.textContaining('25 questions available'), findsOneWidget);

        // Tap "Derivatives" while "All Topics" is on -> must narrow to Derivatives only (12 Qs)
        final derivChip = find.byKey(const Key('custom_quiz_topic_Derivatives'));
        await tester.ensureVisible(derivChip);
        await tester.tap(derivChip);
        await tester.pumpAndSettle();

        expect(find.textContaining('12 questions available'), findsOneWidget);
        final allTopicsChip = tester.widget<FilterChip>(
          find.byKey(const Key('custom_quiz_all_topics')),
        );
        expect(allTopicsChip.selected, isFalse);

        // Tap "Integrals" to add -> 12 + 6 = 18 Qs
        final integralsChip =
            find.byKey(const Key('custom_quiz_topic_Integrals'));
        await tester.ensureVisible(integralsChip);
        await tester.tap(integralsChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('18 questions available'), findsOneWidget);

        // Tap "Integrals" again to remove -> back to 12 Qs (Derivatives only)
        await tester.tap(integralsChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('12 questions available'), findsOneWidget);

        // Select 5 Qs and start quiz -> served customPool contains ONLY Derivatives
        final len5 = find.byKey(const Key('custom_quiz_length_5'));
        await tester.ensureVisible(len5);
        await tester.tap(len5);
        await tester.pumpAndSettle();

        final startBtn = find.byKey(const Key('custom_quiz_start_button'));
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
        expect(quiz.customPool, isNotNull);
        expect(quiz.customPool!.length, 12);
        expect(
          quiz.customPool!.every((q) => q.topic == 'Derivatives'),
          isTrue,
        );
      },
    );
  });

  group('Item 3 — Diagnostic varies questions and fixes header', () {
    testWidgets(
      'diagnostic QuizScreen displays Diagnostic header/back label and serves different question sets across different seeds',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: QuizScreen(
              isDiagnostic: true,
              isAdaptive: false,
              diagnosticRandom: Random(101),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Header and back label must say Diagnostic, never Calculus Quiz
        expect(find.text('Diagnostic Quiz'), findsOneWidget);
        expect(find.text('Diagnostic'), findsOneWidget);
        expect(find.text('Calculus Quiz'), findsNothing);

        final firstSeedTexts = <String>{};
        for (final q in QuizQuestionBank.allQuestions) {
          if (find.text(q.questionText).evaluate().isNotEmpty) {
            firstSeedTexts.add(q.questionText);
          }
        }
        expect(firstSeedTexts.length, 1);

        // Two pools with different seeds produce different sets/orders while keeping structure
        final poolA = QuizQuestionBank.buildDiagnosticPool(random: Random(1));
        final poolB = QuizQuestionBank.buildDiagnosticPool(random: Random(2));
        expect(poolA.length, 8);
        expect(poolB.length, 8);
        expect(
          poolA.map((q) => q.id).toList(),
          isNot(equals(poolB.map((q) => q.id).toList())),
        );
      },
    );
  });

  group('Item 4 — Results screen honesty, real summary, exclusive Strengths/Focus', () {
    testWidgets(
      'QuizResultsScreen shows empty state when no recommendations exist and omits hardcoded fallback cards',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuizResultsScreen(
              subject: 'Calculus',
              score: 80,
              grade: 'Grade B',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('results_recommendations_empty')),
          findsOneWidget,
        );
        expect(find.text('No topics to review right now.'), findsOneWidget);
        expect(find.text('Calculus — Derivatives'), findsNothing);
        expect(find.text('Physics — Forces'), findsNothing);
        expect(find.text('3 topics, 24 minutes total.'), findsNothing);
        expect(find.text('Strengths • None yet'), findsOneWidget);
        expect(find.text('Focus • None yet'), findsOneWidget);
      },
    );

    testWidgets(
      'QuizResultsScreen computes dynamic plan summary and keeps Strengths and Focus mutually exclusive',
      (tester) async {
        await MasteryService.updateCache({
          TopicMastery.topicKey('Calculus', 'Derivatives'): TopicMastery(
            subject: 'Calculus',
            topic: 'Derivatives',
            mastery: 0.25,
            updatedAt: DateTime.now().toUtc(),
          ),
          TopicMastery.topicKey('Physics', 'Mechanics'): TopicMastery(
            subject: 'Physics',
            topic: 'Mechanics',
            mastery: 0.50,
            updatedAt: DateTime.now().toUtc(),
          ),
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuizResultsScreen(
              subject: 'Calculus',
              score: 70,
              grade: 'Grade C',
              strongTopics: ['Derivatives', 'Integrals'],
              focusTopics: ['Derivatives', 'Limits'],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // With no recorded attempt durations, both topics fall back to ~5 min -> 2 topics, 10 minutes total.
        expect(find.text('2 topics, 10 minutes total.'), findsOneWidget);
        // 'Derivatives' appeared in focusTopics so it is excluded from Strengths
        expect(find.text('Strengths • Integrals'), findsOneWidget);
        expect(find.text('Focus • Derivatives, Limits'), findsOneWidget);
      },
    );
  });

  group('Item 5 — Hint dialog does not spoil explanation', () {
    testWidgets('Ask Owl for a Hint shows a clue and omits question.explanation',
        (tester) async {
      final firstCalc = QuizQuestionBank.calculusQuestions.first;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: QuizScreen(
            subject: 'Calculus',
            isAdaptive: false,
            customPool: [firstCalc],
            targetQuestionCount: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final hintBtn = find.text('Ask Owl for a Hint');
      await tester.ensureVisible(hintBtn);
      await tester.tap(hintBtn);
      await tester.pumpAndSettle();

      expect(find.text("Owl's Hint"), findsOneWidget);
      expect(find.textContaining('Clue: You can rule out'), findsOneWidget);
      expect(find.textContaining(firstCalc.explanation), findsNothing);
    });
  });

  group('Item 6 — Retake preserves named topic across Results, Hub, Profile', () {
    testWidgets('Retake from QuizResultsScreen recommendation opens QuizScreen for that topic',
        (tester) async {
      await MasteryService.updateCache({
        TopicMastery.topicKey('Biology', 'Cell Structure'): TopicMastery(
          subject: 'Biology',
          topic: 'Cell Structure',
          mastery: 0.25,
          updatedAt: DateTime.now().toUtc(),
        ),
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const QuizResultsScreen(
            subject: 'Biology',
            score: 60,
            grade: 'Grade D',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final retakeBtn = find.text('Retake').first;
      await tester.ensureVisible(retakeBtn);
      await tester.tap(retakeBtn);
      await tester.pumpAndSettle();

      final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
      expect(quiz.subject, 'Biology');
      expect(quiz.topic, 'Cell Structure');
      expect(find.text('Biology — Cell Structure Quiz'), findsOneWidget);
    });

    testWidgets('Retake from RecommendationsHubScreen opens QuizScreen for that topic',
        (tester) async {
      final rec = RecommendationItem(
        subject: 'Calculus',
        topic: 'Derivatives',
        priority: 'High priority',
        timeEstimate: '8 min',
        wrongCount: 2,
        lastAttempt: DateTime.now().toUtc(),
        mastery: 0.3,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RecommendationsHubScreen(initialRecommendations: [rec]),
        ),
      );
      await tester.pumpAndSettle();

      final retakeBtn = find.text('Retake').first;
      await tester.ensureVisible(retakeBtn);
      await tester.tap(retakeBtn);
      await tester.pumpAndSettle();

      final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
      expect(quiz.subject, 'Calculus');
      expect(quiz.topic, 'Derivatives');
      expect(find.text('Calculus — Derivatives Quiz'), findsOneWidget);
    });

    testWidgets('Retake from ProfileScreen quiz history opens QuizScreen for the named topic',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'guest_quiz_scores': jsonEncode([
          {
            'subject': 'Biology — Cell Structure',
            'score': 75,
            'grade': 'Grade C',
            'date': DateTime.now().toIso8601String(),
          },
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final retakeBtn = find.text('Retake').first;
      await tester.ensureVisible(retakeBtn);
      await tester.tap(retakeBtn);
      await tester.pumpAndSettle();

      final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
      expect(quiz.subject, 'Biology');
      expect(quiz.topic, 'Cell Structure');
      expect(find.text('Biology — Cell Structure Quiz'), findsOneWidget);
    });
  });

  group('Item 7 — Review screen shows Retake button, metadata, and empty state',
      () {
    testWidgets(
      'QuizReviewScreen renders hint/time metadata and Retake Quiz button targeting reviewed topic',
      (tester) async {
        final q = QuizQuestionBank.getQuestionsForTopic(
          subject: 'Calculus',
          topic: 'Derivatives',
        ).first;
        final items = [
          QuestionReviewItem(
            question: q,
            selectedOptionIndex: q.correctOptionIndex,
            isCorrect: true,
            hintUsed: true,
            timeTakenMs: 6400,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: QuizReviewScreen(
              subject: 'Calculus',
              topic: 'Derivatives',
              reviewItems: items,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Time: 6.4s'), findsOneWidget);
        expect(find.text('Hint used'), findsOneWidget);

        final retakeBtn = find.byKey(const Key('quiz_review_retake_button'));
        expect(retakeBtn, findsOneWidget);
        await tester.ensureVisible(retakeBtn);
        await tester.tap(retakeBtn);
        await tester.pumpAndSettle();

        final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
        expect(quiz.subject, 'Calculus');
        expect(quiz.topic, 'Derivatives');
        expect(find.text('Calculus — Derivatives Quiz'), findsOneWidget);
      },
    );

    testWidgets(
      'QuizReviewScreen renders honest empty state and Retake button when reviewItems is empty',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuizReviewScreen(
              subject: 'Calculus',
              reviewItems: [],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('quiz_review_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No questions to review yet'), findsOneWidget);
        expect(
          find.byKey(const Key('quiz_review_retake_button')),
          findsOneWidget,
        );
      },
    );
  });

  group('Item 8 — Empty-pool screen has working Back button', () {
    testWidgets('empty customPool renders AppBar Back button that pops safely',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const QuizScreen(
                        subject: 'Calculus',
                        customPool: <QuizQuestion>[],
                      ),
                    ),
                  );
                },
                child: const Text('Launch Empty Quiz'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Launch Empty Quiz'));
      await tester.pumpAndSettle();

      expect(find.text('No questions available.'), findsOneWidget);
      final backBtn = find.byKey(const Key('empty_pool_back_button'));
      expect(backBtn, findsOneWidget);

      await tester.tap(backBtn);
      await tester.pumpAndSettle();

      expect(find.text('Launch Empty Quiz'), findsOneWidget);
    });
  });
}
