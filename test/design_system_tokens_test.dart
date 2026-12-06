import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/constants/app_colors.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/screens/auth/register_screen.dart';
import 'package:study_nest/screens/auth/welcome_screen.dart';
import 'package:study_nest/screens/dashboard/home_screen.dart';
import 'package:study_nest/screens/groups/study_groups_screen.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/screens/planner/planner_screen.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/profile/settings_screen.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/screens/quiz/topics_quizzes_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';
import 'package:study_nest/widgets/empty_state_view.dart';
import 'package:study_nest/widgets/study_components.dart';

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

  group('Phase 2 Design System Tokens & Layout Verification', () {
    testWidgets('ThemeData light and dark themes expose StudyNestColors tokens',
        (tester) async {
      late StudyNestColors lightTokens;
      late StudyNestColors darkTokens;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) {
              lightTokens = context.colors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(lightTokens.scaffoldBackground, const Color(0xFFF8FAFC));
      expect(lightTokens.surface, const Color(0xFFFFFFFF));
      expect(lightTokens.surfaceMuted, const Color(0xFFF1F5F9));
      expect(lightTokens.bannerSurface, const Color(0xFFE2E8F0));
      expect(lightTokens.textPrimary, const Color(0xFF1E293B));
      expect(lightTokens.textSecondary, const Color(0xFF64748B));
      expect(lightTokens.amber, const Color(0xFFF59E0B));
      expect(lightTokens.onAmber, const Color(0xFF1E293B));
      expect(lightTokens.emerald, const Color(0xFF10B981));
      expect(lightTokens.emeraldText, isNot(const Color(0xFF10B981)));
      expect(lightTokens.border, const Color(0xFFE2E8F0));
      expect(lightTokens.error, const Color(0xFFEF4444));

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (context) {
              darkTokens = context.colors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(darkTokens.scaffoldBackground, const Color(0xFF0F172A));
      expect(darkTokens.surface, const Color(0xFF26364F));
      expect(darkTokens.surfaceMuted, const Color(0xFF334155));
      expect(darkTokens.bannerSurface, const Color(0xFF26364F));
      expect(darkTokens.textPrimary, const Color(0xFFFFFFFF));
      expect(darkTokens.textSecondary, const Color(0xFFCBD5E1));
      expect(darkTokens.border, const Color(0xFF334155));
    });

    testWidgets('Primary buttons meet 52px minimum height across shared components and screens',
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
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: StudyPrimaryButton(
                label: 'Start review',
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(ElevatedButton)).height,
        greaterThanOrEqualTo(52.0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RecommendationsHubScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.widgetWithText(ElevatedButton, 'Start Recommended Plan'))
            .height,
        greaterThanOrEqualTo(52.0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.widgetWithText(ElevatedButton, '+ Create Study Group'))
            .height,
        greaterThanOrEqualTo(52.0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.widgetWithText(ElevatedButton, '+ Add Study Session'))
            .height,
        greaterThanOrEqualTo(52.0),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const QuizScreen(subject: 'Calculus'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.widgetWithText(ElevatedButton, 'Next question'))
            .height,
        greaterThanOrEqualTo(52.0),
      );
    });

    testWidgets('Cards and EmptyStateView use 16px border radius',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                StudyCard(child: Text('Study card')),
                EmptyStateView(
                  icon: Icons.quiz_outlined,
                  title: 'Empty',
                  message: 'Take a quiz',
                ),
              ],
            ),
          ),
        ),
      );

      final studyCardContainer = tester.widget<Container>(
        find
            .ancestor(of: find.text('Study card'), matching: find.byType(Container))
            .first,
      );
      final cardDeco = studyCardContainer.decoration as BoxDecoration;
      expect(cardDeco.borderRadius, BorderRadius.circular(16));

      final emptyContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(EmptyStateView),
              matching: find.byType(Container),
            )
            .first,
      );
      final emptyDeco = emptyContainer.decoration as BoxDecoration;
      expect(emptyDeco.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('Page horizontal gutter is 24px on screens at 390px width',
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
          home: const WelcomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final welcomeCtaRect =
          tester.getRect(find.widgetWithText(ElevatedButton, 'Create account'));
      expect(welcomeCtaRect.left, 24.0);
      expect(390.0 - welcomeCtaRect.right, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RecommendationsHubScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final hubHeaderRect =
          tester.getRect(find.text('Targeted Focus Topics'));
      expect(hubHeaderRect.left, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const TopicsQuizzesScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final topicsTitleRect = tester.getRect(find.text('Quizzes & Topics'));
      expect(topicsTitleRect.left, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MaterialsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final materialsTitleRect = tester.getRect(find.text('Study Materials'));
      expect(materialsTitleRect.left, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final groupsCtaRect = tester.getRect(
        find.widgetWithText(ElevatedButton, '+ Create Study Group'),
      );
      expect(groupsCtaRect.left, 24.0);
      expect(390.0 - groupsCtaRect.right, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final plannerCtaRect = tester.getRect(
        find.widgetWithText(ElevatedButton, '+ Add Study Session'),
      );
      expect(plannerCtaRect.left, 24.0);
      expect(390.0 - plannerCtaRect.right, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final profileTitleRect = tester.getRect(find.text('Profile & Progress'));
      expect(profileTitleRect.left, 24.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final settingsPrefRect = tester.getRect(find.text('Preferences'));
      expect(settingsPrefRect.left, 24.0);
    });

    testWidgets('Welcome primary CTA Create account still routes to RegisterScreen',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const WelcomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final cta = find.widgetWithText(ElevatedButton, 'Create account');
      expect(cta, findsOneWidget);
      expect(tester.getSize(cta).height, greaterThanOrEqualTo(52.0));

      await tester.ensureVisible(cta);
      await tester.tap(cta);
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('QuizResultsScreen renders in light and dark mode without overflow',
        (tester) async {
      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'ds-res-1',
          questionId: 'calc_1',
          subject: 'Calculus',
          topic: 'Derivatives',
          correct: false,
          timeTakenMs: 3000,
          hintUsed: false,
          answeredAt: DateTime.now().toUtc(),
        ),
      );

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            home: const QuizResultsScreen(
              subject: 'Calculus',
              score: 80,
              grade: 'Grade B',
              strongTopics: ['Integrals'],
              focusTopics: ['Derivatives'],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('80%'), findsOneWidget);
      }
    });

    test('No hardcoded Color(0x...) literals remain in lib/screens, lib/widgets, or lib/utils',
        () {
      final hexPattern = RegExp(r'Color\(0x[0-9A-Fa-f]+\)');
      final dirs = [
        Directory('lib/screens'),
        Directory('lib/widgets'),
        Directory('lib/utils'),
      ];
      final offending = <String>[];
      for (final dir in dirs) {
        if (!dir.existsSync()) continue;
        for (final entity in dir.listSync(recursive: true)) {
          if (entity is File && entity.path.endsWith('.dart')) {
            final content = entity.readAsStringSync();
            if (hexPattern.hasMatch(content)) {
              offending.add(entity.path);
            }
          }
        }
      }
      expect(offending, isEmpty,
          reason: 'Screens, widgets, and utils must read colors from tokens');
    });

    testWidgets('HomeScreen respects MediaQuery disableAnimations', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: HomeScreen(nowProvider: () => DateTime(2026, 12, 6, 14, 0)),
          ),
        ),
      );
      await tester.pump();
      final y0 = tester.getTopLeft(find.byKey(const Key('home_owl_mascot'))).dy;
      await tester.pump(const Duration(milliseconds: 500));
      final y500 = tester.getTopLeft(find.byKey(const Key('home_owl_mascot'))).dy;
      expect(y500, y0);
    });
  });
}
