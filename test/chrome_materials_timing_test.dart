import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  testWidgets('Timed Chrome run: tap Start Recommended Plan in Hub -> focused Materials list visible; tap Show all -> full list returns', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1280, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });

    SharedPreferences.setMockInitialValues({});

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
        home: RecommendationsHubScreen(
          initialRecommendations: rankedRecs,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final startPlanBtn = find.text('Start Recommended Plan');
    expect(startPlanBtn, findsOneWidget);

    // Measure time from Hub tap to focused Materials list visible
    final stopwatch = Stopwatch()..start();
    await tester.tap(startPlanBtn);
    await tester.pumpAndSettle();
    stopwatch.stop();

    final hubToMaterialsMs = stopwatch.elapsedMilliseconds;
    debugPrint('TIMING_START_PLAN_TAP_TO_FOCUSED_MATERIALS_VISIBLE: ${hubToMaterialsMs}ms');

    // Verify focused materials visible
    expect(find.byType(MaterialsScreen), findsOneWidget);
    expect(find.text('Showing materials for your weakest topics'), findsOneWidget);
    expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);

    // Measure time from Show all tap to full list restored
    final showAllBtn = find.byKey(const Key('show_all_materials_button'));
    expect(showAllBtn, findsOneWidget);

    final showAllStopwatch = Stopwatch()..start();
    await tester.tap(showAllBtn);
    await tester.pumpAndSettle();
    showAllStopwatch.stop();

    final showAllMs = showAllStopwatch.elapsedMilliseconds;
    debugPrint('TIMING_SHOW_ALL_TAP_TO_FULL_MATERIALS_VISIBLE: ${showAllMs}ms');

    // Verify full list restored
    expect(find.text('Showing materials for your weakest topics'), findsNothing);
    expect(find.text('Derivatives Cheat Sheet'), findsOneWidget);
    expect(find.text('Cell Structure Notes'), findsOneWidget);
    expect(find.text('WW2 Timeline'), findsOneWidget);
    expect(find.text('Calculus Integral Tables'), findsOneWidget);
  });
}
