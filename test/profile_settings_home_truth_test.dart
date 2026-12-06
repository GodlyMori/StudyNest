import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/constants/app_colors.dart';
import 'package:study_nest/data/study_materials.dart';
import 'package:study_nest/ml/question_attempt.dart';
import 'package:study_nest/models/flashcard.dart';
import 'package:study_nest/screens/dashboard/home_screen.dart';
import 'package:study_nest/screens/dashboard/main_navigation_screen.dart';
import 'package:study_nest/screens/materials/materials_screen.dart';
import 'package:study_nest/screens/planner/add_study_session_screen.dart';
import 'package:study_nest/screens/planner/planner_screen.dart';
import 'package:study_nest/screens/profile/delete_account_screen.dart';
import 'package:study_nest/screens/profile/edit_profile_screen.dart';
import 'package:study_nest/screens/profile/privacy_terms_screen.dart';
import 'package:study_nest/screens/profile/profile_screen.dart';
import 'package:study_nest/screens/profile/settings_screen.dart';
import 'package:study_nest/services/attempt_sync_service.dart';
import 'package:study_nest/services/flashcard_service.dart';
import 'package:study_nest/services/mastery_service.dart';
import 'package:study_nest/services/material_download_service.dart';
import 'package:study_nest/services/notification_service.dart';
import 'package:study_nest/services/planner_service.dart';
import 'package:study_nest/services/recommendation_engine.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/services/xp_service.dart';
import 'package:study_nest/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockProfileFilterBuilder extends Fake
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final _MockProfileClient client;
  final String table;
  final String mode;
  final Map<String, dynamic>? updateData;

  _MockProfileFilterBuilder(
    this.client,
    this.table, {
    required this.mode,
    this.updateData,
  });

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(
    String column,
    Object value,
  ) {
    if (mode == 'delete') {
      client.deletedTables.add(table);
    }
    if (mode == 'select') {
      client.lastSelectId = value.toString();
    }
    return this;
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = false,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    return this;
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> limit(
    int count, {
    String? referencedTable,
  }) {
    return this;
  }

  @override
  Future<List<Map<String, dynamic>>> timeout(
    Duration timeLimit, {
    FutureOr<List<Map<String, dynamic>>> Function()? onTimeout,
  }) {
    return Future<List<Map<String, dynamic>>>.value(<Map<String, dynamic>>[]);
  }

  @override
  PostgrestTransformBuilder<Map<String, dynamic>?> maybeSingle() {
    return _MockMaybeSingleTransform(client);
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {
    Function? onError,
  }) {
    if (mode == 'update' && client.shouldFailUpdate) {
      return Future<List<Map<String, dynamic>>>.error(
        Exception('Simulated Supabase update failure'),
      ).then(onValue, onError: onError);
    }
    if (mode == 'update') {
      client.lastUpdateData = updateData;
    }
    return Future.value(<Map<String, dynamic>>[])
        .then(onValue, onError: onError);
  }
}

class _MockMaybeSingleTransform extends Fake
    implements PostgrestTransformBuilder<Map<String, dynamic>?> {
  final _MockProfileClient client;

  _MockMaybeSingleTransform(this.client);

  @override
  Future<R> then<R>(
    FutureOr<R> Function(Map<String, dynamic>? value) onValue, {
    Function? onError,
  }) {
    if (client.shouldFailFetch) {
      return Future<Map<String, dynamic>?>.error(
        Exception('Simulated fetch error'),
      ).then(onValue, onError: onError);
    }
    return Future.value(client.profileRow).then(onValue, onError: onError);
  }
}

class _MockProfileQueryBuilder extends Fake implements SupabaseQueryBuilder {
  final _MockProfileClient client;
  final String table;

  _MockProfileQueryBuilder(this.client, this.table);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([
    String columns = '*',
  ]) {
    return _MockProfileFilterBuilder(client, table, mode: 'select');
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> update(
    Map<dynamic, dynamic> values,
  ) {
    return _MockProfileFilterBuilder(
      client,
      table,
      mode: 'update',
      updateData: Map<String, dynamic>.from(values),
    );
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> delete() {
    return _MockProfileFilterBuilder(client, table, mode: 'delete');
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> upsert(
    Object values, {
    String? onConflict,
    bool ignoreDuplicates = false,
    bool defaultToNull = true,
  }) {
    return _MockProfileFilterBuilder(client, table, mode: 'upsert');
  }
}

class _MockProfileClient extends Fake implements SupabaseClient {
  Map<String, dynamic>? profileRow;
  bool shouldFailFetch = false;
  bool shouldFailUpdate = false;
  String? lastSelectId;
  Map<String, dynamic>? lastUpdateData;
  final List<String> deletedTables = [];

  _MockProfileClient({
    this.profileRow,
    this.shouldFailFetch = false,
    this.shouldFailUpdate = false,
  });

  @override
  SupabaseQueryBuilder from(String table) =>
      _MockProfileQueryBuilder(this, table);
}

User _fakeUser({
  String id = 'user-arthur-123',
  String email = 'arthur@example.com',
}) {
  return User(
    id: id,
    email: email,
    appMetadata: const {},
    userMetadata: const {'display_name': 'Arthur Reyes'},
    aud: 'authenticated',
    createdAt: '2026-12-01T00:00:00Z',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    SupabaseService.instance.functionsInvoker = null;
    SupabaseService.instance.signOutHandler = null;
    MasteryService.invalidateCache();
    RecommendationEngine.invalidateCache();
    await NotificationService.clearAll();
    await MaterialDownloadService.clearAll();
    await FlashcardService.clearAll();
  });

  tearDown(() {
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    SupabaseService.instance.functionsInvoker = null;
    SupabaseService.instance.signOutHandler = null;
  });

  group('Item 1: Settings toggles gating & Sound removal', () {
    test('Push Notifications off prevents scheduling and cancels pending notifications', () async {
      await NotificationService.setPermissionGranted(true);
      await NotificationService.setPushNotificationsEnabled(false);

      await NotificationService.scheduleSessionReminder(
        id: 101,
        title: 'Blocked Quiz Prep',
        body: 'Should not schedule',
        scheduledDateTime: DateTime.now().add(const Duration(hours: 2)),
        dateStr: 'Dec 6',
        timeStr: '4:00 PM',
      );
      expect(await NotificationService.getScheduledReminders(), isEmpty);
      expect(NotificationService.mockScheduledNotifications, isEmpty);

      // Re-enable push, schedule a reminder, then turn push off -> cancels pending
      await NotificationService.setPushNotificationsEnabled(true);
      await NotificationService.scheduleSessionReminder(
        id: 102,
        title: 'Active Reminder',
        body: 'Scheduled while on',
        scheduledDateTime: DateTime.now().add(const Duration(hours: 2)),
        dateStr: 'Dec 6',
        timeStr: '4:00 PM',
      );
      expect((await NotificationService.getScheduledReminders()).length, 1);

      await NotificationService.setPushNotificationsEnabled(false);
      expect(await NotificationService.getScheduledReminders(), isEmpty);
      expect(NotificationService.mockScheduledNotifications, isEmpty);
    });

    testWidgets('Planner due-review saves with reminderEnabled=false when Study Reminders is off', (tester) async {
      await NotificationService.setPermissionGranted(true);
      await NotificationService.setStudyRemindersEnabled(false);

      // Seed overdue review for today
      final reviewedAt = DateTime.now().toUtc().subtract(const Duration(days: 3));
      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'due-att-1',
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

      expect(
        find.textContaining('reminder off, study reminders disabled'),
        findsOneWidget,
      );

      final saved = await PlannerService.getSessionsForDate(DateTime.now());
      expect(saved.length, 1);
      expect(saved.first.reminderEnabled, isFalse);
      expect(saved.first.notificationId, isNull);
      expect(await NotificationService.getScheduledReminders(), isEmpty);
    });

    testWidgets('SettingsScreen no longer displays removed Sound & Mascot Effects toggle', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Sound & Mascot Effects'), findsNothing);
    });
  });

  group('Item 2: EditProfileScreen loads remote profile & reports failures', () {
    testWidgets('EditProfileScreen opens with Supabase profile values rather than wrong defaults or stale prefs', (tester) async {
      SharedPreferences.setMockInitialValues({
        'user_display_name': 'Stale Local Name',
        'user_subjects': ['Calculus'],
      });

      final client = _MockProfileClient(
        profileRow: {
          'id': 'user-arthur-123',
          'display_name': 'Arthur Reyes',
          'subjects': ['Physics', 'History'],
        },
      );
      SupabaseService.instance.mockClient = client;
      SupabaseService.instance.mockCurrentUser = _fakeUser();
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(const MaterialApp(home: EditProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Arthur Reyes'), findsOneWidget);
      expect(find.text('Stale Local Name'), findsNothing);

      final physicsChip = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'Physics'),
      );
      final historyChip = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'History'),
      );
      final calcChip = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'Calculus'),
      );
      expect(physicsChip.selected, isTrue);
      expect(historyChip.selected, isTrue);
      expect(calcChip.selected, isFalse);
    });

    testWidgets('EditProfileScreen shows error state instead of stale local values when remote fetch fails', (tester) async {
      SharedPreferences.setMockInitialValues({
        'user_display_name': 'Stale Local Name',
      });

      final client = _MockProfileClient(shouldFailFetch: true);
      SupabaseService.instance.mockClient = client;
      SupabaseService.instance.mockCurrentUser = _fakeUser();
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(const MaterialApp(home: EditProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Failed to load profile'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Stale Local Name'), findsNothing);
    });

    testWidgets('EditProfileScreen keeps form open and shows error when remote update fails', (tester) async {
      final client = _MockProfileClient(
        profileRow: {
          'id': 'user-arthur-123',
          'display_name': 'Arthur Reyes',
          'subjects': ['Physics'],
        },
        shouldFailUpdate: true,
      );
      SupabaseService.instance.mockClient = client;
      SupabaseService.instance.mockCurrentUser = _fakeUser();
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EditProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Arthur Updated');
      await tester.pump();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(find.textContaining('Failed to save profile'), findsOneWidget);
      expect(find.text('Profile updated successfully!'), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_display_name'), isNull);
    });
  });

  group('Item 3 & Item 4: Delete Account confirmation, full cleanup, and Privacy truth', () {
    testWidgets('DeleteAccountScreen requires dialog confirmation and honors deletion list across Supabase and local storage', (tester) async {
      final client = _MockProfileClient();
      SupabaseService.instance.mockClient = client;
      SupabaseService.instance.mockCurrentUser = _fakeUser();
      SupabaseService.instance.initializedForTesting = true;
      SupabaseService.instance.functionsInvoker = (fn, {body}) async =>
          FunctionResponse(data: {'ok': true}, status: 200);
      SupabaseService.instance.signOutHandler = () async {};

      final mat = StudyMaterialBank.getMaterials().first;
      await MaterialDownloadService.downloadMaterial(mat);
      await NotificationService.setPermissionGranted(true);
      await AddStudySessionScreen.createAndSaveSession(
        title: 'Delete Test Session',
        subject: 'Calculus',
        scheduledDate: DateTime.now(),
        scheduledTime: const TimeOfDay(hour: 15, minute: 0),
        reminderEnabled: true,
      );
      final now = DateTime.now().toUtc();
      await FlashcardService.saveFlashcards(
        [
          Flashcard(
            id: 'fc-del-1',
            materialId: mat.id,
            front: 'Q?',
            back: 'A',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        userId: 'user-arthur-123',
      );

      await tester.pumpWidget(const MaterialApp(home: DeleteAccountScreen()));
      await tester.pumpAndSettle();

      // Honest deletion list names attempts, topic mastery, and flashcards
      expect(find.textContaining('question attempts, topic mastery, flashcards'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Permanently Delete Account'));
      await tester.pumpAndSettle();

      // Confirmation dialog shows user email
      expect(find.text('Confirm Permanent Deletion'), findsOneWidget);
      expect(find.textContaining('arthur@example.com'), findsOneWidget);

      // Cancel aborts deletion cleanly
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(client.deletedTables, isEmpty);
      expect(await MaterialDownloadService.isDownloaded(mat.id), isTrue);

      // Confirm deletion wipes remote tables + local files + reminders
      await tester.tap(find.widgetWithText(ElevatedButton, 'Permanently Delete Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete Forever'));
      await tester.pumpAndSettle();

      expect(
        client.deletedTables,
        containsAll([
          'quiz_scores',
          'question_attempts',
          'topic_mastery',
          'flashcards',
          'group_members',
          'group_messages',
          'group_invites',
          'profiles',
        ]),
      );
      expect(await MaterialDownloadService.getDownloadedIds(), isEmpty);
      expect(
        await NotificationService.getScheduledReminders(userId: 'user-arthur-123'),
        isEmpty,
      );
    });

    testWidgets('PrivacyTermsScreen honestly describes broad profile visibility vs Find Users search exclusion', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PrivacyTermsScreen()));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Any signed-in user can view profile details'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Only authenticated members can view profiles'),
        findsNothing,
      );
    });
  });

  group('Item 5 & Item 8: Settings dark mode & dynamic version footer', () {
    testWidgets('SettingsScreen scaffold background follows light and dark themes', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.light,
          home: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        AppColors.backgroundLight,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        AppColors.primaryDark,
      );
    });

    testWidgets('SettingsScreen footer reads package version when available and omits hardcoded version when unavailable', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      PackageInfo.setMockInitialValues(
        appName: 'StudyNest',
        packageName: 'com.example.study_nest',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );

      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('StudyNest v1.0.0 • Made with Flutter'), findsOneWidget);

      // Unavailable package info falls back without inventing a hardcoded version
      PackageInfo.setMockInitialValues(
        appName: 'StudyNest',
        packageName: 'com.example.study_nest',
        version: '',
        buildNumber: '',
        buildSignature: '',
      );
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('StudyNest • Made with Flutter'), findsOneWidget);
      expect(find.textContaining('v1.0.0'), findsNothing);
    });
  });

  group('Item 6 & Item 7: Home real user, greeting, Owl banner & topic routing', () {
    testWidgets('HomeScreen shows time-aware greeting, profile name, and weakest topic Owl banner', (tester) async {
      final client = _MockProfileClient(
        profileRow: {
          'id': 'user-arthur-123',
          'display_name': 'Arthur Reyes',
          'avatar_initials': 'AR',
        },
      );
      SupabaseService.instance.mockClient = client;
      SupabaseService.instance.mockCurrentUser = _fakeUser();
      SupabaseService.instance.initializedForTesting = true;

      // Seed weak attempt in Physics — Optics & Waves
      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'att-optics-1',
          userId: 'user-arthur-123',
          questionId: 'phys_optics_1',
          subject: 'Physics',
          topic: 'Optics & Waves',
          correct: false,
          answeredAt: DateTime.now().subtract(const Duration(minutes: 5)),
          timeTakenMs: 3200,
          hintUsed: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(nowProvider: () => DateTime(2026, 12, 6, 9, 30)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Good morning,'), findsOneWidget);
      expect(find.text('Arthur Reyes'), findsOneWidget);
      expect(find.text('AR'), findsOneWidget);
      expect(find.text('Alvin'), findsNothing);
      expect(find.textContaining('Optics & Waves'), findsWidgets);
      expect(find.textContaining('Calculus check-in'), findsNothing);

      // Check evening greeting via clock helper + guest neutral fallback
      SupabaseService.instance.mockCurrentUser = null;
      SupabaseService.instance.initializedForTesting = false;
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: HomeScreen(nowProvider: () => DateTime(2026, 12, 6, 20, 0)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Good evening,'), findsOneWidget);
      expect(find.text('Guest Student'), findsOneWidget);
      expect(find.text('Alvin'), findsNothing);
    });

    testWidgets('Home high-mastery review recommendation opens MaterialsScreen filtered to that topic', (tester) async {
      // Seed high mastery (> 0.7) for Physics — Optics & Waves so tap routes to MaterialsScreen
      for (var i = 0; i < 4; i++) {
        await MasteryService.tracker.recordAttempt(
          QuestionAttempt(
            id: 'att-high-optics-$i',
            questionId: 'phys_opt_$i',
            subject: 'Physics',
            topic: 'Optics & Waves',
            correct: true,
            answeredAt: DateTime.now().subtract(Duration(minutes: 5 - i)),
            timeTakenMs: 2500,
            hintUsed: false,
          ),
        );
      }

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pumpAndSettle();

      final recCard = find.text('Physics — Optics & Waves');
      expect(recCard, findsOneWidget);
      await tester.ensureVisible(recCard);
      await tester.pumpAndSettle();
      await tester.tap(recCard);
      await tester.pumpAndSettle();

      expect(find.byType(MaterialsScreen), findsOneWidget);
      expect(find.text('Showing materials for Optics & Waves'), findsOneWidget);
      expect(find.text('Optics & Waves Guide'), findsOneWidget);
      expect(find.text('Derivatives Cheat Sheet'), findsNothing);
    });
  });

  group('Item 9 & Item 10: Real Profile topics/history & tab-switch auto-refresh', () {
    testWidgets('ProfileScreen never shows hardcoded _coreTopics or fake Calculus/Grade B history fallbacks', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'guest_quiz_scores',
        '[{"score": 82, "date": "2026-12-06T10:00:00Z"}]',
      );

      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pumpAndSettle();

      // Zero hardcoded core topics when no attempts/mastery exist
      expect(find.text('No topic mastery yet'), findsOneWidget);
      expect(find.text('Newton’s Laws'), findsNothing);
      expect(find.text('Genetics'), findsNothing);

      // Incomplete history row does NOT invent Calculus or Grade B
      expect(find.text('Calculus'), findsNothing);
      expect(find.textContaining('Grade B'), findsNothing);
      expect(find.text('Recent • 82%'), findsOneWidget);
    });

    testWidgets('Switching to Profile tab in MainNavigationScreen refreshes ProfileScreen automatically', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));
      await tester.pumpAndSettle();

      // Switch to Profile tab first: initially 0 XP and empty topic mastery
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('No topic mastery yet'), findsOneWidget);
      expect(find.textContaining('0 XP'), findsWidgets);

      // Leave Profile tab (to Home), then record quiz XP and an attempt in Physics
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      await AttemptSyncService.logger.logAttempt(
        questionId: 'phys_opt_sync',
        subject: 'Physics',
        topic: 'Optics & Waves',
        correct: true,
        timeTakenMs: 2500,
        hintUsed: false,
      );
      final newTotalXp = await XpService.recordQuizFinish();
      await MasteryService.tracker.recordAttempt(
        QuestionAttempt(
          id: 'att-sync-tab',
          questionId: 'phys_opt_sync',
          subject: 'Physics',
          topic: 'Optics & Waves',
          correct: true,
          timeTakenMs: 2500,
          hintUsed: false,
          answeredAt: DateTime.now().toUtc(),
        ),
      );

      // Switch back to Profile tab -> must refresh without restarting app
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(newTotalXp, greaterThan(0));
      expect(find.byKey(const Key('topic_card_Optics & Waves')), findsOneWidget);
      expect(find.textContaining('$newTotalXp XP'), findsWidgets);
    });
  });
}
