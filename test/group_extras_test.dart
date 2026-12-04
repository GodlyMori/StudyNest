import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/models/group_member.dart';
import 'package:study_nest/models/study_group.dart';
import 'package:study_nest/screens/groups/group_detail_screen.dart';
import 'package:study_nest/services/group_extras_service.dart';
import 'package:study_nest/services/group_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/supabase_service.dart';

class _ExtrasMockSupabaseClient implements SupabaseClient {
  final Map<String, List<Map<String, dynamic>>> tables;
  _ExtrasMockSupabaseClient(this.tables);

  @override
  SupabaseQueryBuilder from(String table) => _ExtrasMockTableBuilder(tables[table] ?? []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExtrasMockTableBuilder implements SupabaseQueryBuilder {
  final List<Map<String, dynamic>> rows;
  _ExtrasMockTableBuilder(this.rows);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) =>
      _ExtrasMockFilterBuilder(rows);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExtrasMockFilterBuilder implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>> rows;
  _ExtrasMockFilterBuilder(this.rows);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(String column, Object value) {
    return _ExtrasMockFilterBuilder(rows.where((r) => r[column] == value).toList());
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> inFilter(String column, List values) {
    final set = values.toSet();
    return _ExtrasMockFilterBuilder(rows.where((r) => set.contains(r[column])).toList());
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = true,
    bool nullsFirst = false,
    String? referencedTable,
  }) =>
      _ExtrasMockTransformBuilder(rows);

  @override
  Future<R> then<R>(FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {Function? onError}) =>
      Future.value(rows).then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(Function onError, {bool Function(Object error)? test}) =>
      Future.value(rows).catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() => Stream.value(rows);

  @override
  Future<List<Map<String, dynamic>>> timeout(Duration timeLimit, {FutureOr<List<Map<String, dynamic>>> Function()? onTimeout}) =>
      Future.value(rows).timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(FutureOr<void> Function() action) =>
      Future.value(rows).whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExtrasMockTransformBuilder implements PostgrestTransformBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>> rows;
  _ExtrasMockTransformBuilder(this.rows);

  @override
  Future<R> then<R>(FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {Function? onError}) =>
      Future.value(rows).then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(Function onError, {bool Function(Object error)? test}) =>
      Future.value(rows).catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() => Stream.value(rows);

  @override
  Future<List<Map<String, dynamic>>> timeout(Duration timeLimit, {FutureOr<List<Map<String, dynamic>>> Function()? onTimeout}) =>
      Future.value(rows).timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(FutureOr<void> Function() action) =>
      Future.value(rows).whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GroupService.resetToDefaults();
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = null;
  });

  tearDown(() {
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = null;
  });

  group('GroupExtrasService - Leaderboard & Challenges', () {
    test('ranks members with real quiz scores and displays honest empty state for unranked members', () async {
      await GroupExtrasService.clearAll('group_calc_crew');

      const members = [
        GroupMember(id: 'm1', groupId: 'group_calc_crew', userId: 'user_maya', name: 'Maya Santos', role: 'Admin'),
        GroupMember(id: 'm2', groupId: 'group_calc_crew', userId: 'user_jonas', name: 'Jonas Reyes', role: 'Member'),
        GroupMember(id: 'm3', groupId: 'group_calc_crew', userId: 'user_sofia', name: 'Sofia Cruz', role: 'Member'),
      ];

      // Give Maya 90% and 80% (avg 85%)
      await GroupExtrasService.recordMemberScore(userId: 'user_maya', subject: 'Calculus', score: 90);
      await GroupExtrasService.recordMemberScore(userId: 'user_maya', subject: 'Calculus', score: 80);

      // Give Sofia 95% (avg 95%)
      await GroupExtrasService.recordMemberScore(userId: 'user_sofia', subject: 'Calculus', score: 95);

      // Jonas has 0 scores

      final leaderboard = await GroupExtrasService.getGroupLeaderboard('group_calc_crew', members);

      expect(leaderboard.length, 3);

      // #1 Sofia Cruz: 95% avg
      expect(leaderboard[0].name, 'Sofia Cruz');
      expect(leaderboard[0].hasScores, isTrue);
      expect(leaderboard[0].averageScore, 95.0);
      expect(leaderboard[0].quizCount, 1);

      // #2 Maya Santos: 85% avg
      expect(leaderboard[1].name, 'Maya Santos');
      expect(leaderboard[1].hasScores, isTrue);
      expect(leaderboard[1].averageScore, 85.0);
      expect(leaderboard[1].quizCount, 2);

      // #3 Jonas Reyes: no scores ("No quizzes yet")
      expect(leaderboard[2].name, 'Jonas Reyes');
      expect(leaderboard[2].hasScores, isFalse);
      expect(leaderboard[2].averageScore, isNull);
      expect(leaderboard[2].quizCount, 0);
    });

    test('creates a challenge and records ranked attempts', () async {
      await GroupExtrasService.clearAll('group_test');

      final challenge = await GroupExtrasService.createChallenge(
        groupId: 'group_test',
        subject: 'Calculus',
        questionCount: 5,
        creatorId: 'user_maya',
        creatorName: 'Maya Santos',
      );

      expect(challenge.id, startsWith('challenge_group_test'));
      expect(challenge.subject, 'Calculus');
      expect(challenge.questionCount, 5);

      // Maya attempts: 4/5 (80%)
      await GroupExtrasService.recordChallengeAttempt(
        groupId: 'group_test',
        challengeId: challenge.id,
        score: 4,
        total: 5,
        userId: 'user_maya',
        userName: 'Maya Santos',
      );

      // Jonas attempts: 5/5 (100%)
      await GroupExtrasService.recordChallengeAttempt(
        groupId: 'group_test',
        challengeId: challenge.id,
        score: 5,
        total: 5,
        userId: 'user_jonas',
        userName: 'Jonas Reyes',
      );

      final challenges = await GroupExtrasService.getChallenges('group_test');
      expect(challenges.length, 1);
      final loaded = challenges.first;
      expect(loaded.attempts.length, 2);

      // Ranked board: Jonas (100%) #1, Maya (80%) #2
      expect(loaded.attempts[0].userName, 'Jonas Reyes');
      expect(loaded.attempts[0].percentage, 100);
      expect(loaded.attempts[1].userName, 'Maya Santos');
      expect(loaded.attempts[1].percentage, 80);
    });
  });

  group('GroupDetailScreen UI - Leaderboard and Challenges', () {
    testWidgets('renders Leaderboard with real scores and No quizzes yet for unranked members', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const groupId = '11111111-1111-4111-8111-111111111111';
      const user1 = 'user-alpha-1';
      const user2 = 'user-beta-2';

      SupabaseService.instance.mockClient = _ExtrasMockSupabaseClient({
        'groups': [
          {
            'id': groupId,
            'name': 'Calculus Crew',
            'subject': 'Calculus',
            'description': 'Test group',
            'created_by': user1,
            'is_public': true,
          },
        ],
        'group_members': [
          {'id': 'gm1', 'group_id': groupId, 'user_id': user1, 'role': 'admin'},
          {'id': 'gm2', 'group_id': groupId, 'user_id': user2, 'role': 'member'},
        ],
        'profiles': [
          {'id': user1, 'display_name': 'Alvin Legarbes'},
          {'id': user2, 'display_name': 'Sam Rivera'},
        ],
        'quiz_scores': [
          {'user_id': user1, 'score': 90},
        ],
      });
      SupabaseService.instance.mockCurrentUser = const User(
        id: user1,
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-11-01',
      );
      SupabaseService.instance.initializedForTesting = true;
      NetworkService.mockIsOnline = true;

      const group = StudyGroup(
        id: groupId,
        name: 'Calculus Crew',
        subject: 'Calculus',
        description: 'Test group',
        createdBy: user1,
        memberCount: 2,
        onlineCount: 2,
        isPublic: true,
        isJoined: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: GroupDetailScreen(group: group),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Leaderboard section exists
      expect(find.text('Leaderboard'), findsOneWidget);
      expect(find.byKey(const Key('group_leaderboard_container')), findsOneWidget);

      // Alvin has 90% avg (1 quiz)
      expect(find.text('90% avg (1 quiz)'), findsOneWidget);

      // Sam has no quizzes yet
      expect(find.text('No quizzes yet'), findsOneWidget);

      // Verify Quiz Challenges section and + Challenge button
      expect(find.text('Quiz Challenges'), findsOneWidget);
      expect(find.byKey(const Key('create_challenge_button')), findsOneWidget);
    });

    testWidgets('creates challenge via dialog and displays challenge card with Take Challenge', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await GroupExtrasService.clearAll('group_calc_crew');

      const group = StudyGroup(
        id: 'group_calc_crew',
        name: 'Calculus Crew',
        subject: 'Calculus',
        description: 'Test group',
        memberCount: 3,
        onlineCount: 2,
        isPublic: true,
        isJoined: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: GroupDetailScreen(group: group),
        ),
      );
      await tester.pumpAndSettle();

      // Tap + Challenge button
      await tester.tap(find.byKey(const Key('create_challenge_button')));
      await tester.pumpAndSettle();

      expect(find.text('Start a Quiz Challenge'), findsOneWidget);
      expect(find.byKey(const Key('confirm_create_challenge_button')), findsOneWidget);

      // Tap Confirm Create Challenge
      await tester.tap(find.byKey(const Key('confirm_create_challenge_button')));
      await tester.pumpAndSettle();

      // Verify Challenge card appeared
      expect(find.text('Take Challenge'), findsOneWidget);
      expect(find.text('Calculus • 5 Questions'), findsOneWidget);
      expect(find.text('Ranked Board'), findsOneWidget);
      expect(find.text('No attempts yet. Be the first to complete this challenge!'), findsOneWidget);
    });
  });
}
