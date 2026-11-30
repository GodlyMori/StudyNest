import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/ml/bkt_mastery.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/services/attempt_sync_service.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  tearDown(() {
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  group('Quiz Results Responsiveness and Caching Tests', () {
    testWidgets('results screen navigates without awaiting the persistence chain', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: QuizScreen(subject: 'Calculus'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(QuizScreen), findsOneWidget);

      // Answer all questions until finish button is available
      for (var i = 1; i <= 10; i++) {
        final optionFinder = find.byKey(const Key('quiz_option_0'));
        await tester.ensureVisible(optionFinder);
        await tester.tap(optionFinder);
        await tester.pumpAndSettle();

        if (i < 10) {
          final nextBtn = find.text('Next question \u2192');
          await tester.ensureVisible(nextBtn);
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();
        } else {
          final finishBtn = find.text('Finish Quiz \u2192');
          await tester.ensureVisible(finishBtn);

          // Tap finish button: navigation occurs immediately without awaiting persistence
          await tester.tap(finishBtn);
          await tester.pumpAndSettle();

          expect(
            find.byType(QuizResultsScreen),
            findsOneWidget,
            reason: 'QuizResultsScreen must be pushed immediately without awaiting remote persistence',
          );

          // Verify the quiz screen was replaced
          expect(find.byType(QuizScreen), findsNothing);
          expect(find.text('Your Results'), findsOneWidget);
        }
      }
    });

    test('cache-reuse test: second getRankedRecommendations within TTL does not refetch', () async {
      // Seed initial topic mastery
      final testMasteries = {
        'Calculus:Derivatives': TopicMastery(
          subject: 'Calculus',
          topic: 'Derivatives',
          mastery: 0.45,
          updatedAt: DateTime.now().toUtc(),
        ),
        'Calculus:Integrals': TopicMastery(
          subject: 'Calculus',
          topic: 'Integrals',
          mastery: 0.85,
          updatedAt: DateTime.now().toUtc(),
        ),
      };
      await MasteryService.updateCache(testMasteries);

      // First call computes recommendations and populates cache
      final firstCall = await RecommendationEngine.getRankedRecommendations();
      expect(firstCall.isNotEmpty, isTrue);

      // Second call within TTL: must return identical cached result reference
      final secondCall = await RecommendationEngine.getRankedRecommendations();
      expect(identical(firstCall, secondCall), isTrue, reason: 'Second call within TTL must return cached reference');

      // Invalidating cache forces a refetch
      RecommendationEngine.invalidateCache();
      MasteryService.invalidateCache();

      final thirdCall = await RecommendationEngine.getRankedRecommendations();
      expect(identical(firstCall, thirdCall), isFalse, reason: 'After invalidating cache, a new result must be computed');
    });

    test('logging an attempt invalidates the in-memory cache', () async {
      final testMasteries = {
        'Calculus:Limits': TopicMastery(
          subject: 'Calculus',
          topic: 'Limits',
          mastery: 0.5,
          updatedAt: DateTime.now().toUtc(),
        ),
      };
      await MasteryService.updateCache(testMasteries);

      final beforeAttempt = await RecommendationEngine.getRankedRecommendations();
      expect(beforeAttempt, isNotEmpty);

      // Log a new attempt via AttemptSyncService.logger
      await AttemptSyncService.logger.logAttempt(
        questionId: 'calc_limits_1',
        subject: 'Calculus',
        topic: 'Limits',
        correct: true,
        timeTakenMs: 1500,
        hintUsed: false,
      );

      // Re-seed masteries with updated value
      await MasteryService.updateCache({
        'Calculus:Limits': TopicMastery(
          subject: 'Calculus',
          topic: 'Limits',
          mastery: 0.72,
          updatedAt: DateTime.now().toUtc(),
        ),
      });

      // After attempt logged, cache was invalidated so new call returns freshly ranked result
      final afterAttempt = await RecommendationEngine.getRankedRecommendations();
      expect(identical(beforeAttempt, afterAttempt), isFalse);
    });
  });
}
