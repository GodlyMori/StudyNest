import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/constants/app_assets.dart';
import 'package:study_nest/screens/dashboard/home_screen.dart';
import 'package:study_nest/screens/owl_chat/owl_chat_screen.dart';
import 'package:study_nest/screens/pro/ollie_looks_screen.dart';
import 'package:study_nest/screens/pro/pro_paywall_screen.dart';
import 'package:study_nest/screens/pro/pro_widgets.dart';
import 'package:study_nest/screens/pro/streak_freeze_screen.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/owl_chat_service.dart';
import 'package:study_nest/services/pro_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/streak_service.dart';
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

OwlStudentData _emptyStudentData() => const OwlStudentData(
      displayName: 'Guest Student',
      currentStreak: 3,
      totalXp: 120,
      currentLevel: 2,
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

  group('Chat with Ollie — free daily cap & Pro unlimited', () {
    test('daily count persists per user and resets on new local calendar day',
        () async {
      final day1 = DateTime(2026, 12, 13, 10, 0);
      final day2 = DateTime(2026, 12, 14, 0, 5);

      expect(await ProService.getDailyChatCount(now: day1), 0);
      expect(await ProService.remainingFreeChatQuestions(now: day1), 10);

      for (var i = 0; i < 9; i++) {
        await ProService.incrementDailyChatCount(now: day1);
      }
      expect(await ProService.getDailyChatCount(now: day1), 9);
      expect(await ProService.remainingFreeChatQuestions(now: day1), 1);

      await ProService.incrementDailyChatCount(now: day1);
      expect(await ProService.getDailyChatCount(now: day1), 10);
      expect(await ProService.remainingFreeChatQuestions(now: day1), 0);

      // Different signed-in user starts at zero on the same day.
      SupabaseService.instance.mockCurrentUser = _testUser('user-b');
      expect(await ProService.getDailyChatCount(now: day1), 0);
      expect(await ProService.remainingFreeChatQuestions(now: day1), 10);

      // Guest on the next local calendar day resets to 10 left.
      SupabaseService.instance.mockCurrentUser = null;
      expect(await ProService.getDailyChatCount(now: day2), 0);
      expect(await ProService.remainingFreeChatQuestions(now: day2), 10);
    });

    testWidgets(
      'free user sees remaining caption countdown (10 -> 1 -> 0), 11th send shows limit sheet, preserves typed text, and Go unlimited unlocks immediately',
      (tester) async {
        final now = DateTime(2026, 12, 13, 14, 0);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OwlChatScreen(
              initialData: _emptyStudentData(),
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 2),
        );

        expect(find.text('10 free questions left today'), findsOneWidget);

        // 1st question via suggestion chip counts toward quota.
        await tester.tap(find.text('What should I study next?'));
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 2),
        );
        expect(find.text('9 free questions left today'), findsOneWidget);

        // Send 8 more questions via input bar and verify singular 1-left caption.
        for (var i = 2; i <= 9; i++) {
          await tester.enterText(find.byType(TextField), 'Question $i');
          await tester.tap(find.byIcon(Icons.arrow_forward));
          await tester.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 2),
          );
        }
        expect(find.text('1 free question left today'), findsOneWidget);

        // 10th question via input bar hits 0 left.
        await tester.enterText(find.byType(TextField), 'Question 10');
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 2),
        );
        expect(find.text('No free questions left today'), findsOneWidget);
        expect(await ProService.getDailyChatCount(now: now), 10);

        // 11th send is blocked: opens limit sheet, preserves typed text, does not append or increment.
        const blockedDraft = 'Can you explain BKT?';
        await tester.enterText(find.byType(TextField), blockedDraft);
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pumpAndSettle();

        expect(
          find.text("You've used today's free questions for Ollie"),
          findsOneWidget,
        );
        expect(
          find.text(
            'Rewarded ads to earn extra questions arrive after launch.',
          ),
          findsOneWidget,
        );
        expect(find.text(blockedDraft), findsOneWidget); // Still in TextField
        expect(await ProService.getDailyChatCount(now: now), 10);

        // Tap Go unlimited with Pro -> Paywall -> Start Pro -> Start exploring -> back to Chat.
        await tester.tap(find.byKey(const Key('chat_limit_go_pro_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ProPaywallScreen), findsOneWidget);

        final startBtn = find.byKey(const Key('pro_start_button'));
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        final exploreBtn = find.byKey(const Key('pro_welcome_start_exploring'));
        await tester.ensureVisible(exploreBtn);
        await tester.tap(exploreBtn);
        await tester.pumpAndSettle();

        // Back on chat: caption gone, draft text intact, and sending now succeeds!
        expect(find.byType(OwlChatScreen), findsOneWidget);
        expect(
          find.byKey(const Key('ollie_chat_remaining_caption')),
          findsNothing,
        );
        final fieldWidget = tester.widget<TextField>(find.byType(TextField));
        expect(fieldWidget.controller?.text, blockedDraft);

        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pumpAndSettle();

        expect(
          find.text("You've used today's free questions for Ollie"),
          findsNothing,
        );
        expect(fieldWidget.controller?.text, isEmpty);
        await tester.drag(find.byType(ListView), const Offset(0, -1500));
        await tester.pumpAndSettle();
        expect(find.text(blockedDraft), findsOneWidget);
      },
    );

    testWidgets(
      'Pro user sends past 10 questions with no limit sheet and no remaining caption',
      (tester) async {
        final now = DateTime(2026, 12, 13, 14, 0);
        await ProService.activate(ProPlan.yearly, now: now);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(ProService.chatCountKeyFor(now), 12);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: OwlChatScreen(
              initialData: _emptyStudentData(),
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('ollie_chat_remaining_caption')),
          findsNothing,
        );

        await tester.enterText(find.byType(TextField), 'Unlimited question');
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pumpAndSettle();

        expect(
          find.text("You've used today's free questions for Ollie"),
          findsNothing,
        );
        expect(find.text('Unlimited question'), findsOneWidget);
      },
    );

    testWidgets(
      'Quiz hint path stays uncapped and does not touch daily chat count',
      (tester) async {
        final now = DateTime.now();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const QuizScreen(subject: 'Calculus', isDiagnostic: false),
          ),
        );
        await tester.pumpAndSettle();

        final hintBtn = find.byKey(const Key('quiz_hint_button'));
        await tester.ensureVisible(hintBtn);
        await tester.tap(hintBtn);
        await tester.pumpAndSettle();

        expect(find.text("Ollie's hint"), findsOneWidget);
        expect(await ProService.getDailyChatCount(now: now), 0);
      },
    );
  });

  group('Streak freeze — Pro monthly bonus on top of free weekly freeze', () {
    test(
      'free user gets 1 weekly freeze; Pro user spends weekly first then monthly bonus in same week, cannot spend bonus twice in one month, and refreshes next month',
      () async {
        // Nov 2026: Mon Nov 9 activity -> Wed Nov 11 spend weekly -> Thu Nov 12 spend Pro bonus -> Fri Nov 13 blocked -> Dec 10 next month refreshes.
        final monNov9 = DateTime(2026, 11, 9, 10, 0);
        final wedNov11 = DateTime(2026, 11, 11, 10, 0);
        final thuNov12 = DateTime(2026, 11, 12, 10, 0);
        final friNov13 = DateTime(2026, 11, 13, 10, 0);
        final dec9Activity = DateTime(2026, 12, 9, 10, 0);
        final dec11 = DateTime(2026, 12, 11, 10, 0);

        // Prior-activity guard still refuses when Pro is active and no prior activity exists.
        final guardBlocked = await StreakService.spendStreakFreeze(
          completedQuizTimestamps: const [],
          now: wedNov11,
          isPro: true,
        );
        expect(guardBlocked, isFalse);

        // Pro active: before spending, weekly is 1 and monthly bonus is available.
        final initialPro = await StreakService.computeStreakData(
          completedQuizTimestamps: [monNov9],
          now: wedNov11,
          isPro: true,
        );
        expect(initialPro.freezesRemaining, 1);
        expect(initialPro.proBonusFreezeAvailable, isTrue);
        expect(initialPro.canUseFreeze, isTrue);

        // First spend consumes weekly freeze first, NOT the Pro monthly bonus.
        expect(
          await StreakService.spendStreakFreeze(
            completedQuizTimestamps: [monNov9],
            now: wedNov11,
            isPro: true,
          ),
          isTrue,
        );
        expect(await StreakService.isProBonusUsedThisMonth(now: wedNov11), isFalse);

        final afterWeekly = await StreakService.computeStreakData(
          completedQuizTimestamps: [monNov9],
          now: thuNov12,
          isPro: true,
        );
        expect(afterWeekly.freezesRemaining, 0);
        expect(afterWeekly.proBonusFreezeAvailable, isTrue);
        expect(afterWeekly.canUseFreeze, isTrue);

        // Free user with weekly already spent cannot spend a second freeze in same week.
        expect(
          await StreakService.spendStreakFreeze(
            completedQuizTimestamps: [monNov9],
            now: thuNov12,
            isPro: false,
          ),
          isFalse,
        );

        // Pro user spends monthly bonus for the second freeze in the same week.
        expect(
          await StreakService.spendStreakFreeze(
            completedQuizTimestamps: [monNov9],
            now: thuNov12,
            isPro: true,
          ),
          isTrue,
        );
        expect(await StreakService.isProBonusUsedThisMonth(now: thuNov12), isTrue);

        // Third spend in same week/month fails.
        expect(
          await StreakService.spendStreakFreeze(
            completedQuizTimestamps: [monNov9],
            now: friNov13,
            isPro: true,
          ),
          isFalse,
        );

        // Next calendar month (Dec 2026) refreshes the Pro bonus.
        final decData = await StreakService.computeStreakData(
          completedQuizTimestamps: [dec9Activity],
          now: dec11,
          isPro: true,
        );
        expect(decData.freezesRemaining, 1);
        expect(decData.proBonusFreezeAvailable, isTrue);
      },
    );

    testWidgets(
      'Profile streak card displays all 5 copy states cleanly and renders Streak freeze + Ollie looks rows',
      (tester) async {
        final now = DateTime.now();
        final twoDaysAgo = now.subtract(const Duration(days: 2));

        // Case 1: Free, weekly available.
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 freeze available this week'), findsOneWidget);
        expect(find.byKey(const Key('profile_streak_freeze_card')), findsOneWidget);
        expect(find.byKey(const Key('profile_ollie_looks_card')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('profile_streak_freeze_card')),
            matching: find.byType(ProPillBadge),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('profile_ollie_looks_card')),
            matching: find.byType(ProPillBadge),
          ),
          findsOneWidget,
        );

        // Case 3: Pro, both available.
        await ProService.activate(ProPlan.yearly, now: now);
        await tester.pumpAndSettle();
        expect(
          find.text('1 freeze available this week, plus your Pro bonus freeze'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('profile_ollie_looks_card')),
            matching: find.byType(ProPillBadge),
          ),
          findsNothing,
        );

        // Case 4: Pro, weekly used, bonus available.
        await StreakService.spendStreakFreeze(
          completedQuizTimestamps: [twoDaysAgo],
          now: now,
          isPro: true,
        );
        await tester.pumpWidget(Container());
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Weekly freeze used — Pro bonus freeze available'),
          findsOneWidget,
        );

        // Case 2: Free, weekly used (+ tappable Pro upsell caption).
        await ProService.cancel(now: now);
        ProService.invalidateCache();
        SharedPreferences.setMockInitialValues({});
        await StreakService.spendStreakFreeze(
          completedQuizTimestamps: [twoDaysAgo],
          now: now,
          isPro: false,
        );
        await tester.pumpWidget(Container());
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Streak freeze used this week (0 remaining)'),
          findsOneWidget,
        );
        expect(find.text('Pro adds one extra freeze a month.'), findsOneWidget);

        // Case 5: Pro, both used.
        await ProService.activate(ProPlan.yearly, now: now);
        await StreakService.spendStreakFreeze(
          completedQuizTimestamps: [twoDaysAgo],
          now: now,
          isPro: true,
        );
        await tester.pumpWidget(Container());
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Streak freezes used — weekly resets next week, Pro bonus next month',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'StreakFreezeScreen displays real statuses and shows Get Pro CTA only when free',
      (tester) async {
        final now = DateTime(2026, 12, 13, 14, 0);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: StreakFreezeScreen(nowProvider: () => now),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Available this week (1 left)'), findsOneWidget);
        expect(find.text('Not on Pro'), findsOneWidget);
        expect(
          find.byKey(const Key('streak_freeze_get_pro_button')),
          findsOneWidget,
        );

        await ProService.activate(ProPlan.monthly, now: now);
        await tester.pumpAndSettle();

        expect(find.text('Available this month'), findsOneWidget);
        expect(
          find.byKey(const Key('streak_freeze_get_pro_button')),
          findsNothing,
        );
      },
    );
  });

  group('Ollie looks — cosmetics picker & Home banner override', () {
    test('look preference isolates per user and lapsed Pro falls back to Auto while keeping stored choice',
        () async {
      final t0 = DateTime(2026, 12, 13, 10, 0);
      final afterExpiry = DateTime(2027, 2, 1, 10, 0);

      // Default is Auto.
      expect(await ProService.loadSelectedLook(now: t0), OllieLook.auto);

      // User A activates Pro and selects Celebrating.
      SupabaseService.instance.mockCurrentUser = _testUser('user-a');
      await ProService.activate(ProPlan.monthly, now: t0);
      await ProService.setSelectedLook(OllieLook.celebrating);
      expect(await ProService.loadSelectedLook(now: t0), OllieLook.celebrating);

      // User B does not inherit User A's look.
      SupabaseService.instance.mockCurrentUser = _testUser('user-b');
      expect(await ProService.loadSelectedLook(now: t0), OllieLook.auto);

      // User A lapses past renewal -> resolves to Auto, while keeping stored key for resubscribe.
      SupabaseService.instance.mockCurrentUser = _testUser('user-a');
      expect(
        await ProService.loadSelectedLook(now: afterExpiry),
        OllieLook.auto,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(ProService.lookStorageKeyFor('user-a')),
        'celebrating',
      );

      // Resubscribing restores Celebrating automatically.
      await ProService.activate(ProPlan.monthly, now: afterExpiry);
      expect(
        await ProService.loadSelectedLook(now: afterExpiry),
        OllieLook.celebrating,
      );
    });

    testWidgets(
      'free look overrides Home banner mascot only while Pro look gates through Paywall and auto-selects on activation',
      (tester) async {
        final now = DateTime(2026, 12, 13, 14, 0);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(body: HomeScreen(nowProvider: () => now)),
          ),
        );
        await tester.pumpAndSettle();

        String homeMascotAsset() {
          final img = tester.widget<Image>(
            find.descendant(
              of: find.byKey(const Key('home_owl_mascot')),
              matching: find.byType(Image),
            ),
          );
          return (img.image as AssetImage).assetName;
        }

        // Default Auto on first open uses waving pose from dialogue.
        expect(homeMascotAsset(), AppAssets.owlWaving);

        // Select free look Sitting -> Home mascot updates without changing dialogue.
        await ProService.setSelectedLook(OllieLook.sitting);
        await tester.pump();
        expect(homeMascotAsset(), AppAssets.owlSitting);

        // Open OllieLooksScreen while free -> tap Pro look Celebrating -> Paywall -> Start Pro.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OllieLooksScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final celebratingCard =
            find.byKey(const Key('ollie_look_card_celebrating'));
        await tester.ensureVisible(celebratingCard);
        await tester.tap(celebratingCard);
        await tester.pumpAndSettle();

        expect(find.byType(ProPaywallScreen), findsOneWidget);

        final startBtn = find.byKey(const Key('pro_start_button'));
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        final exploreBtn = find.byKey(const Key('pro_welcome_start_exploring'));
        await tester.ensureVisible(exploreBtn);
        await tester.tap(exploreBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OllieLooksScreen), findsOneWidget);
        expect(await ProService.loadSelectedLook(), OllieLook.celebrating);
      },
    );
  });

  group('Dark mode smoke tests for Step 2 surfaces', () {
    testWidgets(
      'limit sheet, StreakFreezeScreen, and OllieLooksScreen render in dark mode without overflow',
      (tester) async {
        final now = DateTime(2026, 12, 13, 14, 0);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(ProService.chatCountKeyFor(now), 10);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: OwlChatScreen(
              initialData: _emptyStudentData(),
              nowProvider: () => now,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Hello dark mode');
        await tester.tap(find.byIcon(Icons.arrow_forward));
        await tester.pumpAndSettle();
        expect(
          find.text("You've used today's free questions for Ollie"),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: StreakFreezeScreen(nowProvider: () => now),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Streak freeze'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const OllieLooksScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ollie looks'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
