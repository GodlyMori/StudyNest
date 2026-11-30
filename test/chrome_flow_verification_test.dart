import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/screens/dashboard/main_navigation_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  testWidgets('full flow on Chrome: launch -> Home/Profile -> quiz -> results -> Hub -> back -> scroll results', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1280, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });

    SharedPreferences.setMockInitialValues({});
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();

    // 1. Launch MainNavigationScreen (which builds Home, Profile with streak/freeze, etc.)
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const MainNavigationScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify MainNavigationScreen renders without any layout exceptions
    expect(find.byType(MainNavigationScreen), findsOneWidget);

    // 2. Launch Quiz
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const QuizScreen(subject: 'Calculus'),
      ),
    );
    await tester.pumpAndSettle();

    // Answer questions to reach results screen
    for (var i = 1; i <= 10; i++) {
      final option = find.byKey(const Key('quiz_option_0'));
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();

      if (i < 10) {
        final nextBtn = find.text('Next question \u2192');
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
      } else {
        final finishBtn = find.text('Finish Quiz \u2192');
        await tester.ensureVisible(finishBtn);
        await tester.tap(finishBtn);
        await tester.pumpAndSettle();
      }
    }

    // 3. Results screen rendered
    expect(find.byType(QuizResultsScreen), findsOneWidget);

    // 4. Measure time from Hub tap -> content visible
    final hubButton = find.text('ML Recommendations Hub');
    await tester.ensureVisible(hubButton);

    final stopwatch = Stopwatch()..start();
    await tester.tap(hubButton);
    await tester.pumpAndSettle();
    stopwatch.stop();

    final hubLoadMs = stopwatch.elapsedMilliseconds;
    debugPrint('TIMING_HUB_TAP_TO_CONTENT_VISIBLE: ${hubLoadMs}ms');

    // Verify Hub is rendered with content
    expect(find.byType(RecommendationsHubScreen), findsOneWidget);
    expect(find.text('Recommended Review Plan'), findsOneWidget);
    expect(find.text('Start Recommended Plan'), findsOneWidget);

    // 5. In-app back button tap
    final backButton = find.byTooltip('Back');
    expect(backButton, findsOneWidget);
    await tester.tap(backButton);
    await tester.pumpAndSettle();

    // Verify back to QuizResultsScreen
    expect(find.byType(QuizResultsScreen), findsOneWidget);

    // 6. Scroll results screen and measure scroll response
    final scrollStopwatch = Stopwatch()..start();
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    scrollStopwatch.stop();

    final scrollMs = scrollStopwatch.elapsedMilliseconds;
    debugPrint('TIMING_RESULTS_SCROLL_RESPONSE: ${scrollMs}ms');

    // Results screen remains interactive
    expect(find.byType(QuizResultsScreen), findsOneWidget);
  });
}
