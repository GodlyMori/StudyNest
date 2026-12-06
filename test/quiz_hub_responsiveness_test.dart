import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/ml/bkt_mastery.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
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

  testWidgets('Hub shows content promptly after a quiz from cached data', (tester) async {
    // 1. Seed fresh post-quiz topic mastery into cache (as _finishQuiz does)
    final freshMasteries = {
      'Calculus:Derivatives': TopicMastery(
        subject: 'Calculus',
        topic: 'Derivatives',
        mastery: 0.35,
        updatedAt: DateTime.now().toUtc(),
      ),
      'Calculus:Limits': TopicMastery(
        subject: 'Calculus',
        topic: 'Limits',
        mastery: 0.75,
        updatedAt: DateTime.now().toUtc(),
      ),
    };
    await MasteryService.updateCache(freshMasteries);

    // 2. Preload ranked recommendations (as QuizResultsScreen does in initState)
    final initialRecs = await RecommendationEngine.getRankedRecommendations();
    expect(initialRecs, isNotEmpty);

    // 3. Simulate background persistence running recordTopicReview
    await MasteryService.tracker.recordTopicReview(
      subject: 'Calculus',
      topic: 'Derivatives',
      correctCount: 1,
      totalCount: 3,
    );

    // Verify cache was NOT wiped by recordTopicReview
    final secondRecs = await RecommendationEngine.getRankedRecommendations();
    expect(identical(initialRecs, secondRecs), isTrue,
        reason: 'Background recordTopicReview must keep fresh recommendations cache valid');

    // 4. Pump QuizResultsScreen with the quiz result and initial recommendations
    await tester.pumpWidget(
      MaterialApp(
        home: QuizResultsScreen(
          subject: 'Calculus',
          score: 80,
          grade: 'Grade B',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 5. Tap ML Recommendations Hub on the results screen
    final hubButton = find.text('ML Recommendations Hub');
    await tester.ensureVisible(hubButton);
    await tester.tap(hubButton);
    await tester.pumpAndSettle();

    // 6. Hub is visible immediately with the dark Review Plan card and recommendation content
    expect(find.byType(RecommendationsHubScreen), findsOneWidget);
    expect(find.text('Recommended Review Plan'), findsOneWidget);
    expect(find.text('Ranked by your weakest topics and spaced repetition schedule. Focus where you need it most.'), findsOneWidget);
    expect(find.text('Start Recommended Plan'), findsOneWidget);

    // Verify recommendation card is visible (Derivatives ranked first due to low mastery)
    expect(find.textContaining('Derivatives'), findsOneWidget);
  });
}
