import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/constants/app_assets.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/screens/auth/login_screen.dart';
import 'package:study_nest/screens/auth/welcome_screen.dart';
import 'package:study_nest/screens/dashboard/home_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/supabase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  group('Part 1 — Welcome screen side-by-side Owl hero layout', () {
    testWidgets(
      'places larger Owl hero on the right beside title/copy on 390x844 mobile without clipping',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
        await tester.pumpAndSettle();

        // Deleted legacy footer row and second subtitle line
        expect(find.byKey(const Key('welcome_footer_login')), findsNothing);
        expect(find.byKey(const Key('welcome_footer_register')), findsNothing);
        expect(find.byKey(const Key('welcome_footer_forgot')), findsNothing);
        expect(find.text('Forgot password?'), findsNothing);
        expect(
          find.text('ML-driven recommendations, made for how you actually learn.'),
          findsNothing,
        );

        // Side-by-side larger Owl stage on the right beside the StudyNest text column
        final owlFinder = find.byKey(const Key('welcome_owl_hero'));
        expect(owlFinder, findsOneWidget);
        final owlRect = tester.getRect(owlFinder);
        final titleRect = tester.getRect(find.text('StudyNest'));
        final subtitleRect =
            tester.getRect(find.text('An intelligent, adaptive study companion'));
        final cardRect =
            tester.getRect(find.text('Ready for your Calculus check-in?'));
        final getStartedRect = tester.getRect(find.text('Create account'));
        final guestRect = tester.getRect(find.text('Continue as guest'));
        final loginRect =
            tester.getRect(find.text('Already have an account? Log in'));

        // Owl sits on-screen, beside text (title to the left of Owl), and larger vertically (> 200px)
        expect(owlRect.height, greaterThan(200));
        expect(owlRect.width, greaterThanOrEqualTo(168));
        expect(owlRect.left, greaterThanOrEqualTo(titleRect.right));
        expect(owlRect.right, lessThanOrEqualTo(390));
        expect(owlRect.top, greaterThanOrEqualTo(0));

        // Text stacks cleanly left-to-bottom while speech card & CTAs sit underneath
        expect(titleRect.bottom, lessThan(subtitleRect.top));
        expect(owlRect.bottom, lessThan(cardRect.top));
        expect(cardRect.bottom, lessThan(getStartedRect.top));
        expect(getStartedRect.bottom, lessThan(guestRect.top));
        expect(guestRect.bottom, lessThan(loginRect.top));
      },
    );

    testWidgets(
      'uses spacious side-by-side two-column showcase on 1280x800 desktop web',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
        await tester.pumpAndSettle();

        final owlRect = tester.getRect(find.byKey(const Key('welcome_owl_hero')));
        final titleRect = tester.getRect(find.text('StudyNest'));
        final ctaRect = tester.getRect(find.text('Create account'));

        expect(owlRect.width, greaterThanOrEqualTo(320));
        expect(owlRect.height, greaterThanOrEqualTo(320));
        expect(owlRect.left, greaterThan(titleRect.right));
        expect(owlRect.left, greaterThan(ctaRect.right));
      },
    );

    testWidgets(
      'Login screen centers the Owl and Welcome back header text on 390x844 mobile',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
        await tester.pumpAndSettle();

        final owlRect = tester.getRect(find.byKey(const Key('login_owl_hero')));
        final titleRect = tester.getRect(find.text('Welcome back'));
        final subtitleRect =
            tester.getRect(find.text('Log in to continue learning.'));

        expect(owlRect.center.dx, closeTo(195.0, 2.0));
        expect(titleRect.center.dx, closeTo(195.0, 2.0));
        expect(subtitleRect.center.dx, closeTo(195.0, 2.0));
        expect(owlRect.bottom, lessThan(titleRect.top));
        expect(titleRect.bottom, lessThan(subtitleRect.top));
      },
    );
  });

  group('Part 2 — Home centered banner & Figma 1:1 spacing', () {
    testWidgets(
      'Home banner centers Owl + bubble as one unrotated unit inside the 92px band',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: HomeScreen(nowProvider: () => DateTime(2026, 12, 6, 14, 0)),
          ),
        );
        await tester.pumpAndSettle();

        final bandRect = tester.getRect(find.byKey(const Key('home_owl_banner_band')));
        final rowRect = tester.getRect(find.byKey(const Key('home_owl_banner_row')));
        final mascotRect = tester.getRect(find.byKey(const Key('home_owl_mascot')));
        final bubbleRect = tester.getRect(find.byKey(const Key('home_owl_bubble')));

        // Band is full-bleed 92px high
        expect(bandRect.left, 0);
        expect(bandRect.width, 390);
        expect(bandRect.height, 92);

        // Whole row centered horizontally with equal left and right margins
        final leftMargin = rowRect.left;
        final rightMargin = 390.0 - rowRect.right;
        expect((leftMargin - rightMargin).abs(), lessThanOrEqualTo(1.5));

        // Owl is fully inside the band (no negative left, no cropping, no rotation)
        expect(mascotRect.left, greaterThanOrEqualTo(24));
        expect(mascotRect.top, greaterThanOrEqualTo(bandRect.top));
        expect(mascotRect.bottom, lessThanOrEqualTo(bandRect.bottom));
        expect(mascotRect.right, lessThan(bubbleRect.left));

        // Notification dot is hidden when there are no due reviews or new recommendations
        expect(find.byKey(const Key('home_owl_notification_dot')), findsNothing);
      },
    );

    testWidgets(
      'Notification dot shows (12px amber) when reviews are due or recommendation is new',
      (tester) async {
        final reviewedAt = DateTime.now().toUtc().subtract(const Duration(days: 3));
        await MasteryService.tracker.recordAttempt(
          QuestionAttempt(
            id: 'dot-seed',
            questionId: 'calc_1',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: false,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: reviewedAt,
          ),
        );
        await MasteryService.tracker.recordTopicReview(
          subject: 'Calculus',
          topic: 'Derivatives',
          correctCount: 5,
          totalCount: 10,
          reviewedAt: reviewedAt,
        );

        await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
        await tester.pumpAndSettle();

        final dotFinder = find.byKey(const Key('home_owl_notification_dot'));
        expect(dotFinder, findsOneWidget);
        final dotSize = tester.getSize(dotFinder);
        expect(dotSize.width, 12);
        expect(dotSize.height, 12);
      },
    );

    testWidgets(
      'Home side padding is 24px and key Figma 390x844 offsets align',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await MasteryService.tracker.recordAttempt(
          QuestionAttempt(
            id: 'layout-rec-1',
            questionId: 'calc_1',
            subject: 'Calculus',
            topic: 'Derivatives',
            correct: false,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: DateTime.now().subtract(const Duration(minutes: 10)),
          ),
        );
        await MasteryService.tracker.recordAttempt(
          QuestionAttempt(
            id: 'layout-rec-2',
            questionId: 'bio_1',
            subject: 'Biology',
            topic: 'Cell Structure',
            correct: true,
            timeTakenMs: 3000,
            hintUsed: false,
            answeredAt: DateTime.now().subtract(const Duration(minutes: 5)),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                padding: EdgeInsets.only(top: 44),
              ),
              child: HomeScreen(nowProvider: () => DateTime(2026, 12, 6, 14, 0)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final greetingRect = tester.getRect(find.text('Good afternoon,'));
        final nameRect = tester.getRect(find.text('Guest Student'));
        final avatarRect = tester.getRect(
          find.ancestor(of: find.text('G'), matching: find.byType(Container)).first,
        );
        final streakRect = tester.getRect(
          find.ancestor(
            of: find.byKey(const Key('home_streak_chip_text')),
            matching: find.byType(Container),
          ).first,
        );
        final xpRect = tester.getRect(
          find.ancestor(
            of: find.byKey(const Key('home_xp_chip_text')),
            matching: find.byType(Container),
          ).first,
        );
        final bandRect = tester.getRect(find.byKey(const Key('home_owl_banner_band')));
        final quickHeadingRect = tester.getRect(find.text('Quick actions'));
        final card1Rect = tester.getRect(
          find.ancestor(
            of: find.text('Take Assessment'),
            matching: find.byType(Material),
          ).first,
        );
        final card2Rect = tester.getRect(
          find.ancestor(
            of: find.text('My Study Groups'),
            matching: find.byType(Material),
          ).first,
        );
        final card3Rect = tester.getRect(
          find.ancestor(
            of: find.text('Study Schedule'),
            matching: find.byType(Material),
          ).first,
        );

        // 24px side margins & header y=54 / x=322 avatar
        expect(greetingRect.left, 24);
        expect(greetingRect.top, 54);
        expect(nameRect.left, 24);
        expect(nameRect.top, closeTo(72, 4));
        expect(avatarRect.left, 322);
        expect(avatarRect.top, 54);
        expect(avatarRect.width, 44);
        expect(390 - avatarRect.right, 24);

        // Streak pill x=24 y~118 h=36; XP pill w~170 right edge at 366; 12px gap
        expect(streakRect.left, 24);
        expect(streakRect.top, closeTo(118, 8));
        expect(streakRect.height, 36);
        expect(streakRect.width, closeTo(160, 2));
        expect(xpRect.left - streakRect.right, 12);
        expect(xpRect.height, 36);
        expect(xpRect.width, closeTo(170, 2));
        expect(390 - xpRect.right, 24);

        // Band y~184 h=92
        expect(bandRect.top, closeTo(184, 8));
        expect(bandRect.height, 92);

        // Quick actions 24px padding, 84px card height, 12px row & col gap
        expect(quickHeadingRect.left, 24);
        expect(card1Rect.left, 24);
        expect(card1Rect.height, 84);
        expect(card2Rect.left - card1Rect.right, 12);
        expect(390 - card2Rect.right, 24);
        expect(card3Rect.top - card1Rect.bottom, 12);
      },
    );
  });

  group('Part 3 — Pose mapping, dialogue non-repeat, and idle bob motion', () {
    test(
      'selectBannerPrompt returns matching Owl pose for first open, milestone, weakest quiz, reviews due, late night, and default',
      () {
        final daytime = DateTime(2026, 12, 6, 14, 0);
        final lateNight = DateTime(2026, 12, 6, 23, 30);
        final weakQuizRec = RecommendationItem(
          subject: 'Physics',
          topic: 'Optics & Waves',
          priority: 'High priority',
          timeEstimate: '6 min',
          wrongCount: 2,
          lastAttempt: daytime,
          mastery: 0.35,
        );

        final firstOpen = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: true,
          streak: 1,
          leveledUp: false,
          level: 1,
          dueCount: 0,
          recommendations: [weakQuizRec],
          now: daytime,
        );
        expect(firstOpen.assetPath, AppAssets.owlWaving);

        final milestone = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: false,
          streak: 7,
          leveledUp: false,
          level: 1,
          dueCount: 2,
          recommendations: [weakQuizRec],
          now: daytime,
        );
        expect(milestone.assetPath, AppAssets.owlCelebrating);
        expect(milestone.line, contains('7-day streak'));

        final levelUp = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: false,
          streak: 3,
          leveledUp: true,
          level: 4,
          dueCount: 0,
          recommendations: [weakQuizRec],
          now: daytime,
        );
        expect(levelUp.assetPath, AppAssets.owlCelebrating);
        expect(levelUp.line, contains('Level 4'));

        final weakestQuiz = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: false,
          streak: 2,
          leveledUp: false,
          level: 1,
          dueCount: 0,
          recommendations: [weakQuizRec],
          now: daytime,
        );
        expect(weakestQuiz.assetPath, AppAssets.owlThinking);
        expect(weakestQuiz.line, contains('Optics & Waves'));
        expect(weakestQuiz.line, contains('6 min'));

        final reviewsDue = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: false,
          streak: 2,
          leveledUp: false,
          level: 1,
          dueCount: 3,
          recommendations: [weakQuizRec],
          now: daytime,
        );
        expect(reviewsDue.assetPath, AppAssets.owlReading);
        expect(reviewsDue.line, contains('3 reviews'));

        final sleeping = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: false,
          streak: 2,
          leveledUp: false,
          level: 1,
          dueCount: 2,
          recommendations: [weakQuizRec],
          now: lateNight,
        );
        expect(sleeping.assetPath, AppAssets.owlSleeping);

        final fallback = HomeScreen.selectBannerPrompt(
          isFirstOpenToday: false,
          streak: 0,
          leveledUp: false,
          level: 1,
          dueCount: 0,
          recommendations: const [],
          now: daytime,
        );
        expect(fallback.assetPath, AppAssets.owlSitting);
      },
    );

    testWidgets(
      'Dialogue never repeats previously shown line across consecutive Home builds',
      (tester) async {
        DateTime now() => DateTime(2026, 12, 6, 14, 0);

        await tester.pumpWidget(MaterialApp(home: HomeScreen(nowProvider: now)));
        await tester.pumpAndSettle();
        final line1 = tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('home_owl_banner_line')),
                matching: find.byType(Text),
              ),
            )
            .data;

        await tester.pumpWidget(
          MaterialApp(home: HomeScreen(refreshTrigger: 1, nowProvider: now)),
        );
        await tester.pumpAndSettle();
        final line2 = tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('home_owl_banner_line')),
                matching: find.byType(Text),
              ),
            )
            .data;

        await tester.pumpWidget(
          MaterialApp(home: HomeScreen(refreshTrigger: 2, nowProvider: now)),
        );
        await tester.pumpAndSettle();
        final line3 = tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('home_owl_banner_line')),
                matching: find.byType(Text),
              ),
            )
            .data;

        expect(line1, isNotNull);
        expect(line2, isNotNull);
        expect(line3, isNotNull);
        expect(line2, isNot(equals(line1)));
        expect(line3, isNot(equals(line2)));
      },
    );

    testWidgets(
      'Idle bob animation oscillates vertically (~4px) and stops cleanly on dispose',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: HomeScreen(
              forceIdleBobForTest: true,
              nowProvider: () => DateTime(2026, 12, 6, 14, 0),
            ),
          ),
        );
        await tester.pump();
        final yAt0 = tester.getTopLeft(find.byKey(const Key('home_owl_mascot'))).dy;

        // 500ms = quarter period of 2s sine wave -> peak downward displacement (+2px)
        await tester.pump(const Duration(milliseconds: 500));
        final yAt500 =
            tester.getTopLeft(find.byKey(const Key('home_owl_mascot'))).dy;

        // 1500ms = three-quarter period -> peak upward displacement (-2px)
        await tester.pump(const Duration(milliseconds: 1000));
        final yAt1500 =
            tester.getTopLeft(find.byKey(const Key('home_owl_mascot'))).dy;

        expect((yAt500 - yAt0).abs(), greaterThan(1.0));
        expect((yAt500 - yAt1500).abs(), closeTo(4.0, 0.5));

        // Disposing stops AnimationController without Ticker leak errors
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
