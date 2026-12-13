import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/models/study_session.dart';
import 'package:study_nest/screens/planner/add_study_session_screen.dart';
import 'package:study_nest/screens/planner/planner_screen.dart';
import 'package:study_nest/services/attempt_sync_service.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/notification_service.dart';
import 'package:study_nest/services/planner_service.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';

User _makeUser(String id, {String email = 'user@example.com'}) => User(
      id: id,
      email: email,
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-12-01T00:00:00Z',
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    SupabaseService.instance.signOutHandler = null;
    await NotificationService.clearAll();
    await PlannerService.resetToDefaults();
  });

  tearDown(() async {
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    SupabaseService.instance.signOutHandler = null;
    await NotificationService.clearAll();
    await PlannerService.resetToDefaults();
  });

  group('Item 1 — Delete 3 Wednesday seeds and never re-seed', () {
    test('fresh install returns empty list and writes no seed key', () async {
      final prefs = await SharedPreferences.getInstance();
      final sessions = await PlannerService.getAllSessions();
      expect(sessions, isEmpty);
      expect(prefs.containsKey('study_planner_sessions_guest'), isFalse);
      expect(prefs.containsKey('study_planner_sessions'), isFalse);
    });

    test('one-time cleanup drops the 3 legacy seed ids and keeps real sessions',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final realDate = DateTime(2026, 12, 9);
      await prefs.setString(
        'study_planner_sessions_guest',
        jsonEncode([
          const StudySession(
            id: 'session_calc_checkin',
            title: 'Calculus — Derivatives Check-in',
            subject: 'Calculus',
            date: 'Wed',
            time: '2:00 PM – 2:30 PM',
          ).toJson(),
          const StudySession(
            id: 'session_bio_flashcards',
            title: 'Biology — Cell Structure Flashcards',
            subject: 'Biology',
            date: 'Wed',
            time: '4:30 PM – 5:15 PM',
          ).toJson(),
          const StudySession(
            id: 'session_calc_crew',
            title: 'Calculus Crew — Group Study Session',
            subject: 'Calculus',
            date: 'Wed',
            time: '7:00 PM – 8:00 PM',
          ).toJson(),
          StudySession(
            id: 'user_real_session_1',
            title: 'Real Midterm Prep',
            subject: 'Calculus',
            date: 'Wed',
            scheduledDate: realDate,
            time: '3:00 PM – 4:00 PM',
          ).toJson(),
        ]),
      );

      final loaded = await PlannerService.getAllSessions();
      expect(loaded.length, 1);
      expect(loaded.first.id, 'user_real_session_1');

      final cleanedRaw = prefs.getString('study_planner_sessions_guest')!;
      final cleanedList = jsonDecode(cleanedRaw) as List<dynamic>;
      expect(cleanedList.length, 1);
      expect((cleanedList.first as Map)['id'], 'user_real_session_1');
    });

    test('corrupt stored JSON returns empty list and clears corrupt key',
        () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('study_planner_sessions_guest', '{bad json');

      final sessions = await PlannerService.getAllSessions();
      expect(sessions, isEmpty);
      expect(prefs.containsKey('study_planner_sessions_guest'), isFalse);
    });
  });

  group('Item 2 — Session edit tap + delete UI cancels reminder', () {
    testWidgets(
        'tapping session card opens prefilled edit form and deleting removes card and cancels notification',
        (tester) async {
      await NotificationService.setPermissionGranted(true);
      final now = DateTime.now();
      final today = StudySession.normalizeDate(now);

      final created = await AddStudySessionScreen.createAndSaveSession(
        title: 'Limits Deep Dive',
        subject: 'Calculus',
        scheduledDate: today,
        scheduledTime: const TimeOfDay(hour: 15, minute: 0),
        reminderEnabled: true,
        type: 'Group Study',
        durationMinutes: 60,
      );

      expect(created.notificationId, isNotNull);
      expect((await NotificationService.getScheduledReminders()).length, 1);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Limits Deep Dive'), findsOneWidget);

      // Tap card -> opens Edit Study Session prefilled
      await tester.tap(find.byKey(Key('session_card_${created.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Edit Study Session'), findsOneWidget);
      expect(find.text('Limits Deep Dive'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Long-press session card -> opens Delete confirmation -> Delete removes session & reminder
      await tester.longPress(find.byKey(Key('session_card_${created.id}')));
      await tester.pumpAndSettle();

      expect(find.text('Delete this session?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Limits Deep Dive'), findsNothing);
      expect(await PlannerService.getAllSessions(), isEmpty);
      expect(await NotificationService.getScheduledReminders(), isEmpty);
    });
  });

  group('Item 3 — Real calendar date distinguishes different Wednesdays', () {
    test(
        'sessions on Dec 9 and Dec 16 (both Wednesdays) stay strictly isolated by calendar date',
        () async {
      final dec9 = DateTime(2026, 12, 9);
      final dec16 = DateTime(2026, 12, 16);

      await AddStudySessionScreen.createAndSaveSession(
        title: 'Week 1 Derivatives',
        subject: 'Calculus',
        scheduledDate: dec9,
        scheduledTime: const TimeOfDay(hour: 10, minute: 0),
        reminderEnabled: false,
      );
      await AddStudySessionScreen.createAndSaveSession(
        title: 'Week 2 Integrals',
        subject: 'Calculus',
        scheduledDate: dec16,
        scheduledTime: const TimeOfDay(hour: 10, minute: 0),
        reminderEnabled: false,
      );

      final onDec9 = await PlannerService.getSessionsForDate(dec9);
      final onDec16 = await PlannerService.getSessionsForDate(dec16);

      expect(onDec9.map((s) => s.title).toList(), ['Week 1 Derivatives']);
      expect(onDec16.map((s) => s.title).toList(), ['Week 2 Integrals']);
    });

    test('legacy weekday-only session without scheduledDate resolves to current week',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final refWed = DateTime(2026, 12, 9); // Wednesday
      await prefs.setString(
        'study_planner_sessions_guest',
        jsonEncode([
          {
            'id': 'legacy_user_1',
            'title': 'Legacy Wednesday Drill',
            'subject': 'Physics',
            'date': 'Wed',
            'time': '1:00 PM – 1:30 PM',
            'type': 'Self Study',
            'duration': '30 min',
            'status': 'Scheduled',
            'reminderEnabled': false,
          },
        ]),
      );

      final loaded =
          await PlannerService.getSessionsForDate(refWed);
      expect(loaded.length, 1);
      expect(loaded.first.scheduledDate, DateTime(2026, 12, 9));
      expect(loaded.first.title, 'Legacy Wednesday Drill');
    });
  });

  group('Item 4 — Duration and type pickers on Add Session', () {
    testWidgets(
        'Add Session with 60 min + Group Study computes start+60 end time and persists duration and type',
        (tester) async {
      final futureDate =
          StudySession.normalizeDate(DateTime.now().add(const Duration(days: 2)));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AddStudySessionScreen(
            initialDate: futureDate,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Calculus Problem Jam');
      await tester.pumpAndSettle();

      // Select Type = Group Study
      await tester.tap(find.byKey(const Key('session_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Group Study').last);
      await tester.pumpAndSettle();

      // Select Duration = 60 min
      await tester.ensureVisible(find.byKey(const Key('duration_chip_60')));
      await tester.tap(find.byKey(const Key('duration_chip_60')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save Session'));
      await tester.tap(find.text('Save Session'));
      await tester.pumpAndSettle();

      final saved = await PlannerService.getAllSessions();
      expect(saved.length, 1);
      expect(saved.first.duration, '60 min');
      expect(saved.first.type, 'Group Study');
      // Default start time is 2:00 PM -> end time must be 3:00 PM (start + 60 min)
      expect(saved.first.time, '2:00 PM – 3:00 PM');
      expect(saved.first.scheduledDate, futureDate);
    });
  });

  group('Item 5 — Planner opens on today by default', () {
    testWidgets('initial selected day matches DateTime.now() weekday',
        (tester) async {
      final todayAbbr =
          PlannerScreen.weekDayNames[DateTime.now().weekday - 1];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('$todayAbbr\'s Plan'), findsOneWidget);
    });
  });

  group('Item 6 — Daily Goal card shows real studied minutes', () {
    testWidgets(
        'displays 0 min initially, updates from quiz timeTakenMs + Done sessions, and allows editing goal',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daily Goal: 45 min studied'), findsOneWidget);
      expect(
        find.text('0 min completed today, 45 min left'),
        findsOneWidget,
      );

      // Log 2 minutes of quiz attempts today (120,000 ms) + 1 Done 15-min session today -> 17 min
      await AttemptSyncService.logger.logAttempt(
        questionId: 'q_goal_1',
        subject: 'Calculus',
        topic: 'Derivatives',
        correct: true,
        timeTakenMs: 120000,
        hintUsed: false,
      );
      await AddStudySessionScreen.createAndSaveSession(
        title: 'Quick Flashcards',
        subject: 'Biology',
        scheduledDate: StudySession.normalizeDate(DateTime.now()),
        scheduledTime: const TimeOfDay(hour: 9, minute: 0),
        reminderEnabled: false,
        durationMinutes: 15,
        status: 'Done',
      );

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('17 min completed today, 28 min left'),
        findsOneWidget,
      );

      // Tap Daily Goal card -> edit goal to 30 min
      await tester.tap(find.byKey(const Key('planner_daily_goal_card')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '30 min'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Goal: 30 min studied'), findsOneWidget);
      expect(
        find.text('17 min completed today, 13 min left'),
        findsOneWidget,
      );
    });
  });

  group('Item 7 — Due-review scheduling surfaces permission dialog', () {
    testWidgets(
        'shows Allow Notifications dialog when never asked; declining saves with reminders off and says so',
        (tester) async {
      final reviewedAt =
          DateTime.now().toUtc().subtract(const Duration(days: 3));
      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'due-perm-1',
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

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PlannerScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Calculus — Derivatives'));
      await tester.pumpAndSettle();

      // Permission dialog must surface
      expect(find.text('Allow Notifications?'), findsOneWidget);
      await tester.tap(find.text('Don\'t Allow'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('reminder off, notifications not allowed'),
        findsOneWidget,
      );

      final saved =
          await PlannerService.getSessionsForDate(DateTime.now());
      expect(saved.length, 1);
      expect(saved.first.reminderEnabled, isFalse);
      expect(saved.first.notificationId, isNull);
      expect(await NotificationService.getScheduledReminders(), isEmpty);
    });
  });

  group('Item 8 — Per-user planner & reminder isolation', () {
    test(
        'guest sessions and signed-in user sessions never leak across accounts, and signOut cancels user reminders',
        () async {
      final today = StudySession.normalizeDate(DateTime.now());

      // Guest adds a session + reminder
      SupabaseService.instance.mockCurrentUser = null;
      await AddStudySessionScreen.createAndSaveSession(
        title: 'Guest Only Plan',
        subject: 'History',
        scheduledDate: today,
        scheduledTime: const TimeOfDay(hour: 11, minute: 0),
        reminderEnabled: true,
      );
      expect((await PlannerService.getAllSessions()).length, 1);
      expect((await NotificationService.getScheduledReminders()).length, 1);

      // Sign in as User A -> User A sees zero guest sessions and zero guest reminders
      SupabaseService.instance.mockCurrentUser =
          _makeUser('user-a-uuid', email: 'a@example.com');
      expect(await PlannerService.getAllSessions(), isEmpty);
      expect(await NotificationService.getScheduledReminders(), isEmpty);

      // User A adds their own session + reminder
      await AddStudySessionScreen.createAndSaveSession(
        title: 'User A Plan',
        subject: 'Physics',
        scheduledDate: today,
        scheduledTime: const TimeOfDay(hour: 15, minute: 0),
        reminderEnabled: true,
      );
      expect((await PlannerService.getAllSessions()).length, 1);
      expect((await NotificationService.getScheduledReminders()).length, 1);

      // Sign out User A -> User A's scheduled reminders are cancelled; Guest still has only Guest session
      await SupabaseService.instance.signOut();
      expect(await NotificationService.getScheduledReminders(), isEmpty);

      SupabaseService.instance.mockCurrentUser = null;
      final guestSessions = await PlannerService.getAllSessions();
      expect(guestSessions.map((s) => s.title).toList(), ['Guest Only Plan']);
      expect((await NotificationService.getScheduledReminders()).length, 1);
    });
  });
}
