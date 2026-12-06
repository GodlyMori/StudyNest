import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/services/attempt_sync_service.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';

void main() {
  group('RecommendationEngine BKT ranking & rules fallback (V2 Stage 2.2)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      MasteryService.invalidateCache();
      RecommendationEngine.invalidateCache();
    });

    test('priorityForMastery maps <0.4 High, 0.4-0.7 Medium, >0.7 Low', () {
      expect(RecommendationEngine.priorityForMastery(0.15), 'High priority');
      expect(RecommendationEngine.priorityForMastery(0.39), 'High priority');
      expect(RecommendationEngine.priorityForMastery(0.4), 'Medium');
      expect(RecommendationEngine.priorityForMastery(0.7), 'Medium');
      expect(RecommendationEngine.priorityForMastery(0.71), 'Low');
    });

    test('ranks lowest BKT mastery first when mastery exists, and falls back to rules when no mastery exists yet', () async {
      // Rules-only fallback when no BKT mastery exists yet
      await RecommendationEngine.recordAnswer(
        subject: 'Calculus',
        topic: 'Derivatives',
        isCorrect: false,
      );
      await RecommendationEngine.recordAnswer(
        subject: 'Biology',
        topic: 'Genetics',
        isCorrect: true,
      );

      final rulesRanked = await RecommendationEngine.getRankedRecommendations(forceRefresh: true);
      expect(rulesRanked.length, 2);
      expect(rulesRanked[0].subject, 'Calculus');
      expect(rulesRanked[0].mastery, isNull);

      // Once BKT mastery data exists, ranks lowest BKT mastery first
      SharedPreferences.setMockInitialValues({});
      MasteryService.invalidateCache();
      RecommendationEngine.invalidateCache();

      // Topic A: 2 wrong answers -> low mastery (< 0.4, High priority)
      for (var i = 0; i < 2; i++) {
        final attempt = await AttemptSyncService.logger.logAttempt(
          questionId: 'calc_$i',
          subject: 'Calculus',
          topic: 'Derivatives',
          correct: false,
          timeTakenMs: 3000,
          hintUsed: false,
        );
        await MasteryService.tracker.recordAttempt(attempt);
      }

      // Topic B: 3 correct answers -> high mastery (> 0.7, Low)
      for (var i = 0; i < 3; i++) {
        final attempt = await AttemptSyncService.logger.logAttempt(
          questionId: 'bio_$i',
          subject: 'Biology',
          topic: 'Genetics',
          correct: true,
          timeTakenMs: 3000,
          hintUsed: false,
        );
        await MasteryService.tracker.recordAttempt(attempt);
      }

      final bktRanked = await RecommendationEngine.getRankedRecommendations(forceRefresh: true);
      expect(bktRanked.length, 2);
      expect(bktRanked[0].subject, 'Calculus');
      expect(bktRanked[0].topic, 'Derivatives');
      expect(bktRanked[0].priority, 'High priority');
      expect(bktRanked[0].mastery, isNotNull);
      expect(bktRanked[0].mastery!, lessThan(0.4));

      expect(bktRanked[1].subject, 'Biology');
      expect(bktRanked[1].priority, 'Low');
      expect(bktRanked[1].mastery!, greaterThan(0.7));
    });
  });
}
