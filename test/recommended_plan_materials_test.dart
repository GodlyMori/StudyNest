import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Start Recommended Plan opens Materials filtered to weak topics', () {
    testWidgets('Hub button opens Materials filtered to weak topics in rank order', (tester) async {
      // Recommendations: Rank 1 is Integrals, Rank 2 is Derivatives
      final rankedRecs = [
        RecommendationItem(
          topic: 'Integrals',
          subject: 'Calculus',
          priority: 'High priority',
          timeEstimate: '15 mins',
          wrongCount: 3,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.25,
          reason: '3 wrong answers in Calculus',
        ),
        RecommendationItem(
          topic: 'Derivatives',
          subject: 'Calculus',
          priority: 'Medium',
          timeEstimate: '10 mins',
          wrongCount: 1,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.55,
          reason: '1 wrong answer in Calculus',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RecommendationsHubScreen(
            initialRecommendations: rankedRecs,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RecommendationsHubScreen), findsOneWidget);

      // Tap "Start Recommended Plan"
      final startPlanBtn = find.text('Start Recommended Plan');
      expect(startPlanBtn, findsOneWidget);
      await tester.tap(startPlanBtn);
      await tester.pumpAndSettle();

      // MaterialsScreen is pushed
      expect(find.byType(MaterialsScreen), findsOneWidget);

      // Verify focused banner is displayed
      expect(find.text('Showing materials for your weakest topics'), findsOneWidget);
      expect(find.text('Ranked by your latest quiz recommendations'), findsOneWidget);
      expect(find.byKey(const Key('show_all_materials_button')), findsOneWidget);

      // Verify items are displayed in rank order (Integrals first, then Derivatives)
      expect(find.text('Calculus Integral Tables'), findsOneWidget);
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);

      // Verify other irrelevant materials are not shown in focused view
      expect(find.text('Cell Structure Notes'), findsNothing);
      expect(find.text('WW2 Timeline'), findsNothing);

      // Verify rank order in layout: Calculus Integral Tables appears above Derivatives Cheat Sheet
      final integralsTop = tester.getTopLeft(find.text('Calculus Integral Tables')).dy;
      final derivativesTop = tester.getTopLeft(find.text('Derivatives Cheat Sheet')).dy;
      expect(integralsTop < derivativesTop, isTrue, reason: 'Rank 1 topic material must appear before Rank 2 material');
    });

    testWidgets('Tapping Show all clears the filter and restores full list of materials', (tester) async {
      final rankedRecs = [
        RecommendationItem(
          topic: 'Derivatives',
          subject: 'Calculus',
          priority: 'High priority',
          timeEstimate: '10 mins',
          wrongCount: 2,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.35,
          reason: '2 wrong answers in Calculus',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MaterialsScreen(
            recommendations: rankedRecs,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially focused: only Derivatives is visible
      expect(find.text('Showing materials for your weakest topics'), findsOneWidget);
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
      expect(find.text('WW2 Timeline'), findsNothing);

      // Tap "Show all" action button
      final showAllBtn = find.byKey(const Key('show_all_materials_button'));
      expect(showAllBtn, findsOneWidget);
      await tester.tap(showAllBtn);
      await tester.pumpAndSettle();

      // Focused banner is cleared
      expect(find.text('Showing materials for your weakest topics'), findsNothing);

      // Full list is restored (all 4 materials visible)
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
      expect(find.text('Cell Structure Notes'), findsOneWidget);
      expect(find.text('WW2 Timeline'), findsOneWidget);
      expect(find.text('Calculus Integral Tables'), findsOneWidget);
    });

    testWidgets('Category chips and search continue working while focused', (tester) async {
      final rankedRecs = [
        RecommendationItem(
          topic: 'Derivatives',
          subject: 'Calculus',
          priority: 'High priority',
          timeEstimate: '10 mins',
          wrongCount: 2,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.35,
          reason: '2 wrong answers in Calculus',
        ),
        RecommendationItem(
          topic: 'Cell Structure',
          subject: 'Biology',
          priority: 'High priority',
          timeEstimate: '12 mins',
          wrongCount: 2,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.30,
          reason: '2 wrong answers in Biology',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MaterialsScreen(
            recommendations: rankedRecs,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Both recommended materials are visible
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
      expect(find.text('Cell Structure Notes'), findsOneWidget);

      // Tap 'Maths' category chip: only Derivatives remains
      await tester.tap(find.text('Maths'));
      await tester.pumpAndSettle();
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
      expect(find.text('Cell Structure Notes'), findsNothing);

      // Tap 'All' category chip: both return
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
      expect(find.text('Cell Structure Notes'), findsOneWidget);

      // Search filters within focused recommendations
      await tester.enterText(find.byType(TextField), 'Cell');
      await tester.pumpAndSettle();
      expect(find.text('Cell Structure Notes'), findsOneWidget);
      expect(find.text('Derivatives Cheat Sheet'), findsNothing);

      // Clear search restores both focused recommendations
      await tester.tap(find.bySemanticsLabel('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
      expect(find.text('Cell Structure Notes'), findsOneWidget);
    });

    testWidgets('Focused set with empty matches shows honest empty state pointing to Retake Quiz', (tester) async {
      // Simulate recommendation with subject that has no materials in bank
      final rankedRecs = [
        RecommendationItem(
          topic: 'Ancient Philosophy',
          subject: 'Philosophy',
          priority: 'High priority',
          timeEstimate: '15 mins',
          wrongCount: 3,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.10,
          reason: 'No materials bank exists for Philosophy',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MaterialsScreen(
                        recommendations: rankedRecs,
                      ),
                    ),
                  );
                },
                child: const Text('Open Materials'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Open Materials
      await tester.tap(find.text('Open Materials'));
      await tester.pumpAndSettle();

      // Verify honest empty state is shown
      expect(find.text('No study materials for Ancient Philosophy'), findsOneWidget);
      expect(find.textContaining('Study materials for Ancient Philosophy (Philosophy) are coming soon'), findsOneWidget);

      // Tap Retake Quiz in Hub action to return
      final retakeBtn = find.text('Retake Quiz in Hub');
      expect(retakeBtn, findsOneWidget);
      await tester.tap(retakeBtn);
      await tester.pumpAndSettle();

      // Returned back to caller screen
      expect(find.text('Open Materials'), findsOneWidget);
    });

    testWidgets('Back button navigates back to RecommendationsHubScreen', (tester) async {
      final rankedRecs = [
        RecommendationItem(
          topic: 'Derivatives',
          subject: 'Calculus',
          priority: 'High priority',
          timeEstimate: '10 mins',
          wrongCount: 1,
          lastAttempt: DateTime.now().toUtc(),
          mastery: 0.40,
          reason: '1 wrong answer in Calculus',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RecommendationsHubScreen(
            initialRecommendations: rankedRecs,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Materials
      await tester.tap(find.text('Start Recommended Plan'));
      await tester.pumpAndSettle();

      expect(find.byType(MaterialsScreen), findsOneWidget);

      // In-app back button is present
      final backButton = find.byTooltip('Back');
      expect(backButton, findsOneWidget);

      // Tap back button
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      // Returned to RecommendationsHubScreen
      expect(find.byType(RecommendationsHubScreen), findsOneWidget);
    });
  });
}
