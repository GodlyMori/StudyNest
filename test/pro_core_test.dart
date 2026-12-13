import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/ml/bkt_mastery.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/screens/pro/insights_screen.dart';
import 'package:study_nest/screens/pro/pro_manage_screen.dart';
import 'package:study_nest/screens/pro/pro_paywall_screen.dart';
import 'package:study_nest/screens/pro/pro_welcome_screen.dart';
import 'package:study_nest/screens/pro/pro_widgets.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/services/attempt_sync_service.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/pro_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';

User _testUser(String id) => User(
      id: id,
      email: '$id@example.com',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-12-01T00:00:00Z',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    ProService.invalidateCache();
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  group('ProService entitlement & isolation', () {
    test('activate monthly and yearly sets renewal dates correctly with month clamping', () async {
      final jan31 = DateTime(2026, 1, 31, 10, 0);
      final monthly = await ProService.activate(ProPlan.monthly, now: jan31);
      expect(monthly.isActive, isTrue);
      expect(monthly.plan, ProPlan.monthly);
      expect(monthly.startedAt, jan31);
      expect(monthly.renewalDate, DateTime(2026, 2, 28, 10, 0));
      expect(monthly.cancelled, isFalse);

      final dec13 = DateTime(2026, 12, 13, 9, 30);
      final yearly = await ProService.activate(ProPlan.yearly, now: dec13);
      expect(yearly.plan, ProPlan.yearly);
      expect(yearly.startedAt, dec13);
      expect(yearly.renewalDate, DateTime(2027, 12, 13, 9, 30));
    });

    test('cancelled entitlement stays active until renewal and becomes inactive at/after renewal', () async {
      final start = DateTime(2026, 12, 13, 12, 0);
      await ProService.activate(ProPlan.monthly, now: start);
      final cancelled = await ProService.cancel(now: start);
      expect(cancelled, isNotNull);
      expect(cancelled!.cancelled, isTrue);

      // Active before renewalDate (Jan 13, 2027)
      expect(cancelled.isActiveAt(DateTime(2027, 1, 12, 23, 59)), isTrue);
      // Inactive at and after renewalDate
      expect(cancelled.isActiveAt(DateTime(2027, 1, 13, 12, 0)), isFalse);
      expect(cancelled.isActiveAt(DateTime(2027, 1, 14, 0, 0)), isFalse);

      final loadedAfterExpiry = await ProService.loadEntitlement(
        now: DateTime(2027, 1, 14, 0, 0),
      );
      expect(loadedAfterExpiry, isNull);
    });

    test('per-user entitlement keys stay isolated and restore returns null when absent', () async {
      expect(await ProService.restore(), isNull);

      SupabaseService.instance.mockCurrentUser = _testUser('user-a');
      await ProService.activate(ProPlan.yearly, now: DateTime(2026, 12, 13));
      expect(await ProService.restore(now: DateTime(2026, 12, 14)), isNotNull);

      // Switching to another user or signing out to guest must not inherit user-a Pro
      SupabaseService.instance.mockCurrentUser = _testUser('user-b');
      expect(ProService.activeEntitlementForCurrentUser(DateTime(2026, 12, 14)), isNull);
      expect(await ProService.loadEntitlement(now: DateTime(2026, 12, 14)), isNull);

      SupabaseService.instance.mockCurrentUser = null;
      expect(await ProService.loadEntitlement(now: DateTime(2026, 12, 14)), isNull);
    });
  });

  group('ProPaywallScreen & ProWelcomeScreen', () {
    testWidgets('renders Free/Pro cards, yearly default, preview print, and Maybe later pops without activating', (tester) async {
      var pushedPaywallResult = true;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                final res = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const ProPaywallScreen()),
                );
                pushedPaywallResult = res ?? false;
              },
              child: const Text('Open Paywall'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Paywall'));
      await tester.pumpAndSettle();

      expect(find.text('Learn free. Go further with Pro.'), findsOneWidget);
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('Pro'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('₱49'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);
      expect(find.text('₱399'), findsOneWidget);
      expect(find.text('About ₱33 a month'), findsOneWidget);
      expect(find.text('Save 32%'), findsOneWidget);
      expect(
        find.text('Preview: app-store billing arrives after launch. Starting now unlocks Pro on this device.'),
        findsOneWidget,
      );

      final maybeLater = find.byKey(const Key('pro_maybe_later_button'));
      await tester.ensureVisible(maybeLater);
      await tester.tap(maybeLater);
      await tester.pumpAndSettle();

      expect(pushedPaywallResult, isFalse);
      expect(await ProService.loadEntitlement(), isNull);
    });

    testWidgets('selecting Monthly and tapping Start Pro activates Monthly and replaces with Welcome to Pro', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProPaywallScreen()),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final monthlyCard = find.byKey(const Key('pro_plan_monthly'));
      await tester.ensureVisible(monthlyCard);
      await tester.tap(monthlyCard);
      await tester.pumpAndSettle();

      final startBtn = find.byKey(const Key('pro_start_button'));
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      expect(find.byType(ProWelcomeScreen), findsOneWidget);
      expect(find.byType(ProPaywallScreen), findsNothing);
      expect(find.text('Welcome to Pro'), findsOneWidget);
      expect(find.text('Manage anytime in Profile.'), findsOneWidget);
      expect(find.textContaining('Receipt sent'), findsNothing);

      final active = await ProService.loadEntitlement();
      expect(active, isNotNull);
      expect(active!.plan, ProPlan.monthly);

      // Start exploring pops directly back to caller, bypassing paywall
      final exploreBtn = find.byKey(const Key('pro_welcome_start_exploring'));
      await tester.ensureVisible(exploreBtn);
      await tester.tap(exploreBtn);
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('ProfileScreen Pro entry', () {
    testWidgets('free state shows Upgrade and free caption; active state shows Manage and hides Pro pill on Insights', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('StudyNest Pro'), findsOneWidget);
      expect(find.text('Upgrade'), findsOneWidget);
      expect(find.text('Free plan — the learning loop is yours forever.'), findsOneWidget);
      final insightsCard = find.byKey(const Key('profile_insights_card'));
      expect(insightsCard, findsOneWidget);
      expect(
        find.descendant(of: insightsCard, matching: find.byType(ProPillBadge)),
        findsOneWidget,
      );

      // Activate Pro and verify reactive Profile refresh without app restart
      await ProService.activate(ProPlan.yearly);
      await tester.pumpAndSettle();

      expect(find.text('Manage'), findsOneWidget);
      expect(find.text('Upgrade'), findsNothing);
      expect(find.text('Free plan — the learning loop is yours forever.'), findsNothing);
      expect(
        find.descendant(of: insightsCard, matching: find.byType(ProPillBadge)),
        findsNothing,
      );
    });
  });

  group('InsightsScreen (locked & real-data Pro)', () {
    testWidgets('free shows locked overlay, routes to paywall, and unlocks upon activation without restart', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const InsightsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Insights is a Pro feature'), findsOneWidget);
      expect(
        find.text('Your mastery and recommendations stay free in Quizzes.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('insights_unlock_button')));
      await tester.pumpAndSettle();
      expect(find.byType(ProPaywallScreen), findsOneWidget);

      final startBtn = find.byKey(const Key('pro_start_button'));
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();
      expect(find.byType(ProWelcomeScreen), findsOneWidget);

      final exploreBtn = find.byKey(const Key('pro_welcome_start_exploring'));
      await tester.ensureVisible(exploreBtn);
      await tester.tap(exploreBtn);
      await tester.pumpAndSettle();

      // Insights is now unlocked in the stack
      expect(find.text('Insights is a Pro feature'), findsNothing);
      expect(find.text('Predicted readiness'), findsOneWidget);
      expect(find.text('Take a quiz and your readiness will appear here.'), findsOneWidget);
    });

    testWidgets('active Pro with no data shows honest empty states and no fabricated numbers', (tester) async {
      final now = DateTime(2026, 12, 13, 14, 0);
      await ProService.activate(ProPlan.yearly, now: now);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: InsightsScreen(nowProvider: () => now),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Take a quiz and your readiness will appear here.'), findsOneWidget);
      expect(find.text('Complete quizzes over time to see your weekly accuracy trend.'), findsOneWidget);
      expect(find.text('Take a quiz to uncover the topics that need your focus.'), findsOneWidget);
      expect(find.text('Quiz time this week will appear here once you answer a few questions.'), findsOneWidget);
    });

    testWidgets('active Pro with seeded mastery and attempts computes readiness, focus topics, weekly trend, and study time', (tester) async {
      final now = DateTime(2026, 12, 13, 14, 0);
      await ProService.activate(ProPlan.yearly, now: now);

      final seededMasteries = {
        'Calculus::Derivatives': TopicMastery(
          subject: 'Calculus',
          topic: 'Derivatives',
          mastery: 0.30,
          updatedAt: now,
        ),
        'Biology::Genetics': TopicMastery(
          subject: 'Biology',
          topic: 'Genetics',
          mastery: 0.50,
          updatedAt: now,
        ),
        'History::Renaissance': TopicMastery(
          subject: 'History',
          topic: 'Renaissance',
          mastery: 0.70,
          updatedAt: now,
        ),
        'Physics::Optics': TopicMastery(
          subject: 'Physics',
          topic: 'Optics',
          mastery: 0.90,
          updatedAt: now,
        ),
      };
      await MasteryService.tracker.storage.saveTopicMasteries(null, seededMasteries);
      MasteryService.updateCache(seededMasteries);

      await AttemptSyncService.logger.storage.saveGuestAttempts([
        QuestionAttempt(
          id: 'a1',
          questionId: 'q1',
          subject: 'Calculus',
          topic: 'Derivatives',
          correct: true,
          timeTakenMs: 1800000, // 30m
          hintUsed: false,
          answeredAt: DateTime(2026, 12, 10, 10, 0),
        ),
        QuestionAttempt(
          id: 'a2',
          questionId: 'q2',
          subject: 'Biology',
          topic: 'Genetics',
          correct: false,
          timeTakenMs: 2400000, // 40m -> total 70m = 1h 10m
          hintUsed: false,
          answeredAt: DateTime(2026, 12, 12, 15, 0),
        ),
        QuestionAttempt(
          id: 'a3',
          questionId: 'q3',
          subject: 'History',
          topic: 'Renaissance',
          correct: true,
          timeTakenMs: 300000,
          hintUsed: false,
          answeredAt: DateTime(2026, 12, 3, 11, 0), // Week 3
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: InsightsScreen(nowProvider: () => now),
        ),
      );
      await tester.pumpAndSettle();

      // Mean of (0.30, 0.50, 0.70, 0.90) = 0.60 -> 60% across 4 subjects
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Based on mastery across 4 subjects'), findsOneWidget);
      expect(find.byKey(const Key('insights_trend_chart')), findsOneWidget);
      expect(find.byKey(const Key('insights_study_time_bars')), findsOneWidget);
      expect(find.text('1h 10m this week'), findsOneWidget);

      // 3 weakest focus topics appear; strongest (Optics 90%) does not
      expect(find.text('Derivatives'), findsOneWidget);
      expect(find.text('Genetics'), findsOneWidget);
      expect(find.text('Renaissance'), findsOneWidget);
      expect(find.text('Optics'), findsNothing);
    });
  });

  group('ProManageScreen', () {
    testWidgets('cancel flow updates copy to cancelled state and resume clears cancelled flag', (tester) async {
      final start = DateTime(2026, 12, 13, 10, 0);
      await ProService.activate(ProPlan.yearly, now: start);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const ProManageScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pro is active'), findsOneWidget);
      expect(find.text('Yearly plan — renews 13 Dec 2027'), findsOneWidget);
      expect(find.text('Yearly, ₱399 a year'), findsOneWidget);
      expect(find.text('App store'), findsOneWidget);

      // Restore purchases SnackBar
      await tester.tap(find.byKey(const Key('pro_restore_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Pro is active on this device.'), findsOneWidget);

      // Cancel flow
      final cancelBtn = find.byKey(const Key('pro_cancel_button'));
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      expect(find.text('Cancel Pro?'), findsOneWidget);
      await tester.tap(find.text('Cancel subscription').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Cancels on 13 Dec 2027 — Pro stays on until then'),
        findsOneWidget,
      );
      final cancelledState = await ProService.loadEntitlement();
      expect(cancelledState?.cancelled, isTrue);

      // Resume flow
      final resumeBtn = find.byKey(const Key('pro_resume_button'));
      await tester.ensureVisible(resumeBtn);
      await tester.tap(resumeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Yearly plan — renews 13 Dec 2027'), findsOneWidget);
      final resumedState = await ProService.loadEntitlement();
      expect(resumedState?.cancelled, isFalse);
    });
  });
}
