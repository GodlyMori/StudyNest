import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/services/streak_service.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  testWidgets('reproduce freeze button layout exception in ProfileScreen', (tester) async {
    tester.binding.window.physicalSizeTestValue = const Size(1280, 800);
    tester.binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      tester.binding.window.clearPhysicalSizeTestValue();
      tester.binding.window.clearDevicePixelRatioTestValue();
    });

    SharedPreferences.setMockInitialValues({});

    // Seed activity from 2 days ago so that yesterday is missed and canFreeze is true
    final now = DateTime.now();
    final twoDaysAgo = now.subtract(const Duration(days: 2));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'guest_quiz_scores',
      '[{"subject":"Calculus","score":85,"grade":"Grade B","date":"${twoDaysAgo.toIso8601String()}"}]',
    );

    // Verify canFreeze is indeed true
    final streakData = await StreakService.computeStreakData(
      completedQuizTimestamps: [twoDaysAgo],
      now: now,
    );
    expect(streakData.canUseFreeze, isTrue, reason: 'canUseFreeze must be true to render use_streak_freeze_button');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ProfileScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('use_streak_freeze_button')), findsOneWidget);

    // Tap button to spend streak freeze
    await tester.tap(find.byKey(const Key('use_streak_freeze_button')));
    await tester.pumpAndSettle();

    // After spending, freeze is used this week (0 remaining)
    expect(find.text('Streak freeze used this week (0 remaining)'), findsOneWidget);
    expect(find.byKey(const Key('use_streak_freeze_button')), findsNothing);
  });
}
