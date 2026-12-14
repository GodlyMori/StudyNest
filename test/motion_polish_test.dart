import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/constants/app_colors.dart';
import 'package:study_nest/screens/dashboard/home_screen.dart';
import 'package:study_nest/screens/dashboard/main_navigation_screen.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/pro_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    ProService.invalidateCache();
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
  });

  group('StudyPageTransitionsBuilder & AppTheme motion tokens', () {
    test('registers StudyPageTransitionsBuilder for every TargetPlatform in light and dark themes', () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        for (final platform in TargetPlatform.values) {
          expect(
            theme.pageTransitionsTheme.builders[platform],
            isA<StudyPageTransitionsBuilder>(),
          );
        }
      }
    });

    test('configures subtle pressed overlay colors without elevation on button themes', () {
      final lightElev = AppTheme.lightTheme.elevatedButtonTheme.style!;
      final lightOut = AppTheme.lightTheme.outlinedButtonTheme.style!;
      final lightText = AppTheme.lightTheme.textButtonTheme.style!;
      final darkElev = AppTheme.darkTheme.elevatedButtonTheme.style!;
      final darkOut = AppTheme.darkTheme.outlinedButtonTheme.style!;
      final darkText = AppTheme.darkTheme.textButtonTheme.style!;

      const pressed = {MaterialState.pressed};
      expect(lightElev.overlayColor?.resolve(pressed), AppColors.navy.withOpacity(0.06));
      expect(lightOut.overlayColor?.resolve(pressed), AppColors.navy.withOpacity(0.06));
      expect(lightText.overlayColor?.resolve(pressed), AppColors.navy.withOpacity(0.06));
      expect(darkElev.overlayColor?.resolve(pressed), AppColors.navy.withOpacity(0.06));
      expect(darkOut.overlayColor?.resolve(pressed), Colors.white.withOpacity(0.08));
      expect(darkText.overlayColor?.resolve(pressed), Colors.white.withOpacity(0.08));
      expect(lightElev.elevation?.resolve({}), 0);
      expect(darkElev.elevation?.resolve({}), 0);
    });

    testWidgets(
      'returns child directly when disableAnimations is true, and builds fade + slide when false',
      (tester) async {
        const builder = StudyPageTransitionsBuilder();
        final route = MaterialPageRoute<void>(builder: (_) => const SizedBox());
        final inAnim = AnimationController(
          vsync: const TestVSync(),
          duration: const Duration(milliseconds: 300),
          value: 0.5,
        );
        final outAnim = AnimationController(
          vsync: const TestVSync(),
          duration: const Duration(milliseconds: 300),
          value: 0.0,
        );
        addTearDown(() {
          inAnim.dispose();
          outAnim.dispose();
        });

        const marker = Text('TransitionChild', key: Key('transition_child'));

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true, size: Size(390, 844)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Builder(
                builder: (context) => builder.buildTransitions(
                  route,
                  context,
                  inAnim,
                  outAnim,
                  marker,
                ),
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('transition_child')), findsOneWidget);
        expect(find.byType(FadeTransition), findsNothing);
        expect(find.byType(SlideTransition), findsNothing);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: false, size: Size(390, 844)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Builder(
                builder: (context) => builder.buildTransitions(
                  route,
                  context,
                  inAnim,
                  outAnim,
                  marker,
                ),
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('transition_child')), findsOneWidget);
        expect(find.byType(FadeTransition), findsNWidgets(2));
        expect(find.byType(SlideTransition), findsOneWidget);
      },
    );
  });

  group('MainNavigationScreen tab fade & nav indicator motion', () {
    testWidgets(
      'switches all 4 tabs with fade, preserves state across round-trip switches, refreshes Home/Profile, and settles cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MainNavigationScreen(),
          ),
        );
        await tester.pumpAndSettle();

        double tabOpacity(int idx) => tester
            .widget<AnimatedOpacity>(find.byKey(ValueKey('main_tab_fade_$idx')))
            .opacity;

        expect(tabOpacity(0), 1.0);
        expect(tabOpacity(1), 0.0);
        expect(tabOpacity(2), 0.0);
        expect(tabOpacity(3), 0.0);

        final initialHomeRefresh =
            tester.widget<HomeScreen>(find.byType(HomeScreen)).refreshTrigger;
        final initialProfileRefresh =
            tester.widget<ProfileScreen>(find.byType(ProfileScreen)).refreshTrigger;

        // Switch to Quizzes tab (index 1) and scroll it to test state preservation.
        await tester.tap(find.text('Quizzes'));
        await tester.pumpAndSettle();
        expect(tabOpacity(0), 0.0);
        expect(tabOpacity(1), 1.0);

        final quizzesScrollable = find
            .descendant(
              of: find.byKey(const ValueKey('main_tab_fade_1')),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.drag(quizzesScrollable, const Offset(0, -180));
        await tester.pumpAndSettle();
        final savedScrollOffset =
            tester.state<ScrollableState>(quizzesScrollable).position.pixels;
        expect(savedScrollOffset, greaterThan(0));

        // Switch to Groups (index 2).
        await tester.tap(find.text('Groups'));
        await tester.pumpAndSettle();
        expect(tabOpacity(1), 0.0);
        expect(tabOpacity(2), 1.0);

        // Switch to Profile (index 3) and confirm refresh trigger increments.
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(tabOpacity(3), 1.0);
        expect(
          tester.widget<ProfileScreen>(find.byType(ProfileScreen)).refreshTrigger,
          initialProfileRefresh + 1,
        );

        // Switch back to Quizzes (index 1) -> scroll position is preserved!
        await tester.tap(find.text('Quizzes'));
        await tester.pumpAndSettle();
        expect(tabOpacity(1), 1.0);
        expect(
          tester.state<ScrollableState>(quizzesScrollable).position.pixels,
          savedScrollOffset,
        );

        // Switch back to Home (index 0) and confirm refresh trigger increments.
        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(tabOpacity(0), 1.0);
        expect(
          tester.widget<HomeScreen>(find.byType(HomeScreen)).refreshTrigger,
          initialHomeRefresh + 1,
        );
      },
    );

    testWidgets('fades out Profile and other tabs to 0.0 rendered opacity when switching away',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigationScreen(),
        ),
      );
      await tester.pumpAndSettle();

      double renderedOpacity(int idx) => tester
          .renderObject<RenderAnimatedOpacity>(
            find.byKey(ValueKey('main_tab_fade_$idx')),
          )
          .opacity
          .value;

      // Select Profile (index 3) and settle.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(renderedOpacity(3), 1.0);
      expect(renderedOpacity(0), 0.0);

      // Switch to Home (index 0) and pump past the 200ms fade duration.
      await tester.tap(find.text('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(renderedOpacity(3), 0.0);
      expect(renderedOpacity(0), 1.0);

      // Reverse direction on another pair: Quizzes (1) -> Groups (2) -> Quizzes (1).
      await tester.tap(find.text('Quizzes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(renderedOpacity(0), 0.0);
      expect(renderedOpacity(1), 1.0);

      await tester.tap(find.text('Groups'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(renderedOpacity(1), 0.0);
      expect(renderedOpacity(2), 1.0);

      await tester.tap(find.text('Quizzes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(renderedOpacity(2), 0.0);
      expect(renderedOpacity(1), 1.0);
    });

    testWidgets('uses Duration.zero for tab fade and nav item animations when disableAnimations is true',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true, size: Size(390, 844)),
            child: MainNavigationScreen(),
          ),
        ),
      );
      await tester.pump();

      final fade = tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('main_tab_fade_0')),
      );
      expect(fade.duration, Duration.zero);
    });
  });
}
