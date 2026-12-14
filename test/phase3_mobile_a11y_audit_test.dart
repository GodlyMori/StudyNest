import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/constants/app_colors.dart';
import 'package:study_nest/data/study_materials.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/models/flashcard.dart';
import 'package:study_nest/models/question_review_item.dart';
import 'package:study_nest/models/quiz_question.dart';
import 'package:study_nest/models/study_session.dart';
import 'package:study_nest/screens/auth/forgot_password_screen.dart';
import 'package:study_nest/screens/auth/login_screen.dart';
import 'package:study_nest/screens/auth/register_screen.dart';
import 'package:study_nest/screens/auth/welcome_screen.dart';
import 'package:study_nest/screens/groups/study_groups_screen.dart';
import 'package:study_nest/screens/materials/flashcard_study_screen.dart';
import 'package:study_nest/screens/materials/material_detail_screen.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/screens/owl_chat/owl_chat_screen.dart';
import 'package:study_nest/screens/planner/planner_screen.dart';
import 'package:study_nest/screens/profile/change_password_screen.dart';
import 'package:study_nest/screens/profile/edit_profile_screen.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/profile/settings_screen.dart';
import 'package:study_nest/screens/quiz/custom_quiz_screen.dart';
import 'package:study_nest/screens/quiz/quiz_results_screen.dart';
import 'package:study_nest/screens/quiz/quiz_review_screen.dart';
import 'package:study_nest/screens/quiz/quiz_screen.dart';
import 'package:study_nest/screens/recommendations/recommendations_hub_screen.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/material_download_service.dart';
import 'package:study_nest/services/owl_chat_service.dart';
import 'package:study_nest/services/planner_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';
import 'package:study_nest/widgets/study_components.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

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

  group('Phase 3: WCAG 2.2 AA Theme Contrast Ratios', () {
    test('Light and dark StudyNestColors satisfy WCAG 2.2 AA (4.5:1 text, 3.0:1 UI)',
        () {
      const light = StudyNestColors.light;
      const dark = StudyNestColors.dark;

      // Light mode normal text (>= 4.5:1)
      expect(_contrastRatio(light.textPrimary, light.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textPrimary, light.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textSecondary, light.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textSecondary, light.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textOnMuted, light.surfaceMuted), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textOnMuted, light.bannerSurface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textMuted, light.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.onAmber, light.amber), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.amberDark, light.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.amberDark, light.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.amberDark, light.amberTint), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.emeraldText, light.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.emeraldText, light.emeraldTint), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.errorText, light.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.errorText, light.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.errorText, light.errorTint), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.textLight, AppColors.errorInkLight), greaterThanOrEqualTo(4.5));

      // Light mode non-text UI components & borders (>= 3.0:1)
      expect(_contrastRatio(light.inputBorder, light.surface), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(light.inputBorder, light.scaffoldBackground), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(light.emeraldUi, light.surface), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(light.emeraldUi, light.surfaceMuted), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(light.error, light.surface), greaterThanOrEqualTo(3.0));

      // Dark mode normal text (>= 4.5:1)
      expect(_contrastRatio(dark.textPrimary, dark.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.textPrimary, dark.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.textSecondary, dark.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.textSecondary, dark.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.textOnMuted, dark.surfaceMuted), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.onAmber, dark.amber), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.amberDark, dark.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.amberDark, dark.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.amberDark, dark.amberTint), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.emeraldText, dark.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.emeraldText, dark.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.emeraldText, dark.emeraldTint), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.errorText, dark.scaffoldBackground), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.errorText, dark.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.errorText, dark.errorTint), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.navy, dark.error), greaterThanOrEqualTo(4.5));

      // Dark mode non-text UI components & borders (>= 3.0:1)
      expect(_contrastRatio(dark.inputBorder, dark.surface), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(dark.inputBorder, dark.scaffoldBackground), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(dark.emeraldUi, dark.surface), greaterThanOrEqualTo(3.0));
      expect(_contrastRatio(dark.emeraldUi, dark.surfaceMuted), greaterThanOrEqualTo(3.0));
    });

    testWidgets(
      'Per-screen QuizReview, Settings, EditProfile, ChangePassword, Materials & MaterialDetail pairs satisfy WCAG 2.2 AA in light and dark themes',
      (tester) async {
        final sampleMaterial = StudyMaterialBank.defaultMaterials.first;

        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          final isDark = theme.brightness == Brightness.dark;
          final palette = isDark ? StudyNestColors.dark : StudyNestColors.light;

          // Pairs 1 & 2: QuizReviewScreen 'Correct' metric (20px bold) + 'Correct Answer:' label
          final reviewItems = [
            const QuestionReviewItem(
              question: QuizQuestion(
                id: 'r1',
                subject: 'Calculus',
                topic: 'Derivatives',
                questionText: 'd/dx(x^2)?',
                options: ['2x', 'x', 'x^2', '2'],
                correctOptionIndex: 0,
                explanation: 'Power rule.',
                difficulty: 1,
              ),
              selectedOptionIndex: 0,
              isCorrect: true,
              hintUsed: false,
              timeTakenMs: 2500,
            ),
            const QuestionReviewItem(
              question: QuizQuestion(
                id: 'r2',
                subject: 'Calculus',
                topic: 'Integrals',
                questionText: 'Integral of 2x?',
                options: ['x', 'x^2', '2', '2x^2'],
                correctOptionIndex: 1,
                explanation: 'Antiderivative of 2x.',
                difficulty: 1,
              ),
              selectedOptionIndex: 0,
              isCorrect: false,
              hintUsed: false,
              timeTakenMs: 3200,
            ),
          ];

          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: theme,
              home: QuizReviewScreen(
                subject: 'Calculus',
                reviewItems: reviewItems,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final correctMetricColumn = find.ancestor(
            of: find.text('Correct'),
            matching: find.byType(Column),
          );
          final correctMetricText = tester.widget<Text>(
            find
                .descendant(
                  of: correctMetricColumn,
                  matching: find.text('1'),
                )
                .first,
          );
          expect(
            _contrastRatio(correctMetricText.style!.color!, palette.surface),
            greaterThanOrEqualTo(3.0),
          );

          final correctAnsFinder = find.text('Correct Answer: ');
          await tester.scrollUntilVisible(correctAnsFinder, 200);
          await tester.ensureVisible(correctAnsFinder);
          final correctAnsText = tester.widget<Text>(correctAnsFinder);
          final correctAnsBox = tester.widget<Container>(
            find
                .ancestor(
                  of: correctAnsFinder,
                  matching: find.byType(Container),
                )
                .first,
          );
          final correctAnsBg = Color.alphaBlend(
            (correctAnsBox.decoration! as BoxDecoration).color!,
            palette.surface,
          );
          expect(
            _contrastRatio(correctAnsText.style!.color!, correctAnsBg),
            greaterThanOrEqualTo(4.5),
          );

          // Pair 3 + residual Settings error SnackBar: SettingsScreen
          SupabaseService.instance.mockCurrentUser = const User(
            id: 'audit-user-1',
            appMetadata: {},
            userMetadata: {},
            aud: 'authenticated',
            createdAt: '2026-12-01T00:00:00Z',
          );
          try {
            await tester.pumpWidget(
              MaterialApp(
                key: UniqueKey(),
                theme: theme,
                home: const SettingsScreen(),
              ),
            );
            await tester.pumpAndSettle();

            final hideSwitchFinder =
                find.byKey(const Key('hide_from_search_switch'));
            await tester.ensureVisible(hideSwitchFinder);
            await tester.tap(hideSwitchFinder);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 250));

            final settingsErrSnack = tester.widget<SnackBar>(
              find.byType(SnackBar),
            );
            final settingsErrText = tester.widget<Text>(
              find.textContaining('Failed to update privacy setting:'),
            );
            expect(
              _contrastRatio(
                settingsErrText.style?.color ?? Colors.white,
                settingsErrSnack.backgroundColor!,
              ),
              greaterThanOrEqualTo(4.5),
            );

            final logOutBtnFinder =
                find.widgetWithText(OutlinedButton, 'Log Out');
            await tester.scrollUntilVisible(logOutBtnFinder, 200);
            await tester.ensureVisible(logOutBtnFinder);
            final logOutBtn = tester.widget<OutlinedButton>(logOutBtnFinder);
            final logOutText = tester.widget<Text>(find.text('Log Out'));
            final logOutBg =
                logOutBtn.style?.backgroundColor?.resolve({}) ?? palette.surface;
            expect(
              _contrastRatio(logOutText.style!.color!, logOutBg),
              greaterThanOrEqualTo(4.5),
            );
            final logOutSide = logOutBtn.style?.side?.resolve({});
            expect(logOutSide, isNotNull);
            expect(
              _contrastRatio(logOutSide!.color, palette.scaffoldBackground),
              greaterThanOrEqualTo(3.0),
            );
          } finally {
            SupabaseService.instance.mockCurrentUser = null;
          }

          // Pair 4: EditProfileScreen validation error text
          SharedPreferences.setMockInitialValues({'user_display_name': 'Alex'});
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: theme,
              home: const EditProfileScreen(),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField).first, '');
          final saveProfileFinder =
              find.widgetWithText(ElevatedButton, 'Save Changes');
          await tester.ensureVisible(saveProfileFinder);
          await tester.tap(saveProfileFinder);
          await tester.pumpAndSettle();

          final editErrorText = tester.widget<Text>(
            find.text('Display name cannot be empty.'),
          );
          expect(
            _contrastRatio(
              editErrorText.style!.color!,
              palette.scaffoldBackground,
            ),
            greaterThanOrEqualTo(4.5),
          );

          // Pair 5: ChangePasswordScreen error text + error container
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: theme,
              home: const ChangePasswordScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final pwdFields = find.byType(TextField);
          await tester.enterText(pwdFields.at(0), 'oldpass1');
          await tester.enterText(pwdFields.at(1), 'newpass1');
          await tester.enterText(pwdFields.at(2), 'different1');
          final updatePwdBtn =
              find.widgetWithText(ElevatedButton, 'Update Password');
          await tester.ensureVisible(updatePwdBtn);
          await tester.tap(updatePwdBtn);
          await tester.pumpAndSettle();

          final pwdErrorFinder = find.text('New passwords do not match.');
          final pwdErrorText = tester.widget<Text>(pwdErrorFinder);
          final pwdErrorBox = tester.widget<Container>(
            find
                .ancestor(of: pwdErrorFinder, matching: find.byType(Container))
                .first,
          );
          final pwdErrorBg = Color.alphaBlend(
            (pwdErrorBox.decoration! as BoxDecoration).color!,
            palette.scaffoldBackground,
          );
          expect(
            _contrastRatio(pwdErrorText.style!.color!, pwdErrorBg),
            greaterThanOrEqualTo(4.5),
          );

          // Pair 6: MaterialsScreen offline download SnackBar
          SharedPreferences.setMockInitialValues({});
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: theme,
              home: const MaterialsScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final downloadBtn = find.byIcon(Icons.download_outlined).first;
          await tester.ensureVisible(downloadBtn);
          await tester.tap(downloadBtn);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));

          final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
          final snackContent = tester.widget<Text>(
            find.text('Saved for offline reading'),
          );
          final snackBg = snackBar.backgroundColor!;
          final snackFg = snackContent.style?.color ?? Colors.white;
          expect(_contrastRatio(snackFg, snackBg), greaterThanOrEqualTo(4.5));

          // Pair 7: MaterialDetailScreen downloaded check icon + offline pin banner icon
          await MaterialDownloadService.downloadMaterial(sampleMaterial);
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: theme,
              home: MaterialDetailScreen(material: sampleMaterial),
            ),
          );
          await tester.pumpAndSettle();

          final checkIcon = tester.widget<Icon>(
            find.descendant(
              of: find.widgetWithIcon(IconButton, Icons.check_circle),
              matching: find.byIcon(Icons.check_circle),
            ),
          );
          expect(
            _contrastRatio(checkIcon.color!, palette.surface),
            greaterThanOrEqualTo(3.0),
          );

          final pinFinder = find.byIcon(Icons.offline_pin);
          await tester.ensureVisible(pinFinder);
          final pinIcon = tester.widget<Icon>(pinFinder);
          final pinBannerBox = tester.widget<Container>(
            find
                .ancestor(of: pinFinder, matching: find.byType(Container))
                .first,
          );
          final pinBannerBg = Color.alphaBlend(
            (pinBannerBox.decoration! as BoxDecoration).color!,
            palette.scaffoldBackground,
          );
          expect(
            _contrastRatio(pinIcon.color!, pinBannerBg),
            greaterThanOrEqualTo(3.0),
          );
          final pinBannerText = tester.widget<Text>(
            find.text('Loaded from local copy. Available without wifi.'),
          );
          expect(
            _contrastRatio(pinBannerText.style!.color!, pinBannerBg),
            greaterThanOrEqualTo(4.5),
          );
        }
      },
    );

    testWidgets(
      'buildStudySnackBar meets WCAG AA contrast across all tones in light and dark themes and no raw AppColors.success/error remain in screens/widgets',
      (tester) async {
        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          for (final tone in StudySnackBarTone.values) {
            late SnackBar bar;
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Builder(
                  builder: (context) {
                    bar = buildStudySnackBar(context, 'Status', tone: tone);
                    return const SizedBox.shrink();
                  },
                ),
              ),
            );
            final text = bar.content as Text;
            expect(
              _contrastRatio(text.style!.color!, bar.backgroundColor!),
              greaterThanOrEqualTo(4.5),
            );
          }
        }

        final rawStatusPattern = RegExp(r'\bAppColors\.(?:success|error)\b');
        final offending = <String>[];
        for (final dirPath in ['lib/screens', 'lib/widgets']) {
          for (final entity in Directory(dirPath).listSync(recursive: true)) {
            if (entity is File && entity.path.endsWith('.dart')) {
              final text = entity.readAsStringSync();
              if (rawStatusPattern.hasMatch(text)) {
                offending.add(entity.path);
              }
            }
          }
        }
        expect(offending, isEmpty);
      },
    );
  });

  group('Phase 3: Touch Targets >= 44pt/48dp & Typography >= 12sp', () {
    test('No sub-12px fontSize, Size.zero, or empty BoxConstraints in screens/widgets', () {
      final smallFontPattern = RegExp(r'fontSize:\s*(?:[0-9]|1[01])(?:\.\d+)?\b');
      final offendingFont = <String>[];
      final offendingMinSize = <String>[];
      final offendingConstraints = <String>[];

      for (final dirPath in ['lib/screens', 'lib/widgets']) {
        final dir = Directory(dirPath);
        if (!dir.existsSync()) continue;
        for (final entity in dir.listSync(recursive: true)) {
          if (entity is File && entity.path.endsWith('.dart')) {
            final content = entity.readAsStringSync();
            if (smallFontPattern.hasMatch(content)) offendingFont.add(entity.path);
            if (content.contains('minimumSize: Size.zero')) offendingMinSize.add(entity.path);
            if (content.contains('BoxConstraints()')) offendingConstraints.add(entity.path);
          }
        }
      }

      expect(offendingFont, isEmpty);
      expect(offendingMinSize, isEmpty);
      expect(offendingConstraints, isEmpty);
    });

    testWidgets('Auth screen links and buttons meet >= 44pt touch target height',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
      );
      await tester.pumpAndSettle();

      expect(tester.getSize(find.text('Forgot password?').first).height, greaterThanOrEqualTo(12));
      final forgotTarget = tester.getSize(
        find.ancestor(of: find.text('Forgot password?'), matching: find.byType(InkWell)).first,
      );
      expect(forgotTarget.height, greaterThanOrEqualTo(44.0));
      expect(forgotTarget.width, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(find.byType(ElevatedButton)).height, greaterThanOrEqualTo(52.0));

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const ForgotPasswordScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final backToLogin = tester.getSize(
        find.ancestor(of: find.text('Back to log in'), matching: find.byType(InkWell)).first,
      );
      expect(backToLogin.height, greaterThanOrEqualTo(44.0));
    });

    testWidgets('OwlChatScreen prompt chips and send button meet >= 44/48 touch targets',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const OwlChatScreen(
            initialData: OwlStudentData(
              displayName: 'Test Student',
              currentStreak: 3,
              totalXp: 150,
              currentLevel: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final chipInkWell = find
          .ancestor(
            of: find.text('What should I study next?'),
            matching: find.byType(InkWell),
          )
          .first;
      expect(tester.getSize(chipInkWell).height, greaterThanOrEqualTo(48.0));

      final sendSemantics = find.bySemanticsLabel('Send message to Ollie');
      expect(sendSemantics, findsOneWidget);
      expect(tester.getSize(sendSemantics).width, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(sendSemantics).height, greaterThanOrEqualTo(48.0));
    });

    testWidgets('Materials category pills, clear search, and StudyGroups tabs >= 44pt',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MaterialsScreen()),
      );
      await tester.pumpAndSettle();

      final mathPill = find
          .ancestor(of: find.text('Maths'), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(mathPill).height, greaterThanOrEqualTo(44.0));

      await tester.enterText(find.byType(TextField), 'Calc');
      await tester.pumpAndSettle();
      final clearBtn = find.widgetWithIcon(IconButton, Icons.close);
      expect(clearBtn, findsOneWidget);
      expect(tester.getSize(clearBtn).height, greaterThanOrEqualTo(44.0));
      expect(tester.getSize(clearBtn).width, greaterThanOrEqualTo(48.0));

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final myGroupsTab = find
          .ancestor(of: find.text('My Groups'), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(myGroupsTab).height, greaterThanOrEqualTo(44.0));
    });

    testWidgets('Planner delete_session, QuizResults Start plan/Retake, CustomQuiz Select All >= 44pt',
        (tester) async {
      final now = DateTime.now();
      const weekDays = PlannerScreen.weekDayNames;
      final todayName = weekDays[now.weekday - 1];
      final normalizedToday = StudySession.normalizeDate(now);

      await PlannerService.saveSession(
        StudySession(
          id: 'sess-p3-1',
          date: todayName,
          scheduledDate: normalizedToday,
          time: '09:00 AM',
          title: 'Calculus Review',
          subject: 'Calculus',
          type: 'Practice Quiz',
          duration: '30 min',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PlannerScreen()),
      );
      await tester.pumpAndSettle();

      final deleteBtn = find.byKey(const Key('delete_session_sess-p3-1'));
      expect(deleteBtn, findsOneWidget);
      expect(tester.getSize(deleteBtn).width, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(deleteBtn).height, greaterThanOrEqualTo(48.0));

      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'p3-res-1',
          questionId: 'calc_1',
          subject: 'Calculus',
          topic: 'Derivatives',
          correct: false,
          timeTakenMs: 2000,
          hintUsed: false,
          answeredAt: DateTime.now().toUtc(),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const QuizResultsScreen(
            subject: 'Calculus',
            score: 75,
            grade: 'Grade B',
            strongTopics: ['Integrals'],
            focusTopics: ['Derivatives'],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final startPlanTarget = tester.getSize(
        find.ancestor(of: find.text('Start plan'), matching: find.byType(InkWell)).first,
      );
      expect(startPlanTarget.height, greaterThanOrEqualTo(44.0));
      expect(startPlanTarget.width, greaterThanOrEqualTo(48.0));

      final retakeTarget = tester.getSize(
        find.ancestor(of: find.text('Retake'), matching: find.byType(InkWell)).first,
      );
      expect(retakeTarget.height, greaterThanOrEqualTo(44.0));
      expect(retakeTarget.width, greaterThanOrEqualTo(48.0));

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const CustomQuizScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final toggleAll = find.byKey(const Key('custom_quiz_toggle_all_topics'));
      expect(tester.getSize(toggleAll).height, greaterThanOrEqualTo(44.0));
    });
  });

  group('Phase 3: Semantics, Traversal, Reduced Motion & shadcn API', () {
    testWidgets('Semantics labels, FocusTraversalGroup, and shadcn components render properly',
        (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const RegisterScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FocusTraversalGroup), findsWidgets);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                StudyButton(
                  label: 'Compact Sm',
                  variant: StudyButtonVariant.secondary,
                  size: StudyButtonSize.sm,
                  onPressed: () {},
                ),
                StudyButton(
                  label: 'Destructive',
                  variant: StudyButtonVariant.destructive,
                  size: StudyButtonSize.md,
                  onPressed: () {},
                ),
                const StudyCard(
                  header: Text('Header slot'),
                  footer: Text('Footer slot'),
                  child: Text('Body content'),
                ),
                const StudyAlert(
                  tone: StudyAlertTone.success,
                  title: 'Success',
                  message: 'Saved cleanly.',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Header slot'), findsOneWidget);
      expect(find.text('Footer slot'), findsOneWidget);
      expect(find.text('Saved cleanly.'), findsOneWidget);
      expect(
        tester.getSize(find.widgetWithText(ElevatedButton, 'Compact Sm')).height,
        greaterThanOrEqualTo(44.0),
      );
      expect(
        tester.getSize(find.widgetWithText(ElevatedButton, 'Destructive')).height,
        greaterThanOrEqualTo(48.0),
      );

      handle.dispose();
    });

    testWidgets('QuizScreen, FlashcardStudyScreen & StudyLinearProgress honor disableAnimations',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const QuizScreen(subject: 'Calculus'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final quizAnim = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      expect(quizAnim.duration, Duration.zero);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: FlashcardStudyScreen(
              title: 'Calc Deck',
              cards: [
                Flashcard(
                  id: 'fc-1',
                  materialId: 'm1',
                  front: 'Derivative of x^2?',
                  back: '2x',
                  createdAt: DateTime.utc(2026, 1, 1),
                  updatedAt: DateTime.utc(2026, 1, 1),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final flashAnim = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      expect(flashAnim.duration, Duration.zero);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pump();
      final owlImage = find.descendant(
        of: find.byKey(const Key('welcome_owl_hero')),
        matching: find.byType(Image),
      );
      final immediateDy = tester.getTopLeft(owlImage).dy;
      final settlePumps = await tester.pumpAndSettle();
      expect(settlePumps, 1);
      expect(tester.getTopLeft(owlImage).dy, immediateDy);
    });

    testWidgets('PlannerScreen uses lazy SliverList for long session lists (> 15 items)',
        (tester) async {
      final now = DateTime.now();
      final todayName = PlannerScreen.weekDayNames[now.weekday - 1];
      final normalizedToday = StudySession.normalizeDate(now);

      for (int i = 0; i < 20; i++) {
        await PlannerService.saveSession(
          StudySession(
            id: 'bulk-$i',
            date: todayName,
            scheduledDate: normalizedToday,
            time: '10:${i.toString().padLeft(2, '0')} AM',
            title: 'Session $i',
            subject: 'Calculus',
            type: 'Review Notes',
            duration: '20 min',
          ),
        );
      }

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const PlannerScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CustomScrollView), findsOneWidget);
      expect(find.byType(SliverList), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: RecommendationsHubScreen(
            initialRecommendations: [
              RecommendationItem(
                subject: 'Calculus',
                topic: 'Derivatives',
                priority: 'High priority',
                timeEstimate: '15 min',
                wrongCount: 2,
                lastAttempt: DateTime.utc(2026, 1, 1),
                mastery: 0.4,
                reason: 'Mastery 40%',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SliverList), findsOneWidget);

      SharedPreferences.setMockInitialValues({
        'guest_quiz_scores':
            '[{"subject":"Calculus — Derivatives","score":85,"grade":"Grade B"}]',
      });
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const ProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final profileRetake = tester.getSize(
        find.ancestor(of: find.text('Retake'), matching: find.byType(InkWell)).first,
      );
      expect(profileRetake.height, greaterThanOrEqualTo(44.0));
      expect(profileRetake.width, greaterThanOrEqualTo(48.0));
    });
  });
}
