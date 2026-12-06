import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/models/group_invite.dart';
import 'package:study_nest/models/group_member.dart';
import 'package:study_nest/models/study_group.dart';
import 'package:study_nest/screens/groups/find_users_screen.dart';
import 'package:study_nest/screens/groups/group_detail_screen.dart';
import 'package:study_nest/screens/groups/group_invites_screen.dart';
import 'package:study_nest/screens/groups/study_groups_screen.dart';
import 'package:study_nest/services/group_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';

class _FullMockSupabaseClient implements SupabaseClient {
  final Map<String, List<Map<String, dynamic>>> tables;
  final Set<String> failingSelectTables;

  _FullMockSupabaseClient({
    required this.tables,
    this.failingSelectTables = const {},
  });

  @override
  SupabaseQueryBuilder from(String table) {
    return _FullMockTableBuilder(
      table: table,
      tables: tables,
      failSelect: failingSelectTables.contains(table),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FullMockTableBuilder implements SupabaseQueryBuilder {
  final String table;
  final Map<String, List<Map<String, dynamic>>> tables;
  final bool failSelect;

  _FullMockTableBuilder({
    required this.table,
    required this.tables,
    required this.failSelect,
  });

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) {
    if (failSelect) {
      return _FullMockFilterBuilder(
        table: table,
        tables: tables,
        mode: _QueryMode.select,
        shouldThrow: true,
      );
    }
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: _QueryMode.select,
    );
  }

  @override
  PostgrestFilterBuilder insert(dynamic values, {bool defaultToNull = true}) {
    final list = tables.putIfAbsent(table, () => []);
    Map<String, dynamic> normalizeRow(Map raw) {
      final row = Map<String, dynamic>.from(raw);
      if (table == 'group_messages') {
        row.putIfAbsent(
          'id',
          () => 'srv_${DateTime.now().microsecondsSinceEpoch}_${list.length}',
        );
        row.putIfAbsent('created_at', () => DateTime.now().toUtc().toIso8601String());
      }
      return row;
    }

    if (values is List) {
      list.addAll(values.map((e) => normalizeRow(e as Map)));
    } else if (values is Map) {
      list.add(normalizeRow(values));
    }
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: _QueryMode.insert,
    );
  }

  @override
  PostgrestFilterBuilder update(Map values, {bool defaultToNull = true}) {
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: _QueryMode.update,
      updateValues: Map<String, dynamic>.from(values),
    );
  }

  @override
  PostgrestFilterBuilder delete() {
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: _QueryMode.delete,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

enum _QueryMode { select, insert, update, delete }

class _FullMockFilterBuilder
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final String table;
  final Map<String, List<Map<String, dynamic>>> tables;
  final _QueryMode mode;
  final Map<String, dynamic>? updateValues;
  final List<bool Function(Map<String, dynamic>)> predicates;
  final String? orderColumn;
  final bool orderAscending;
  final int? limitCount;
  final bool shouldThrow;

  _FullMockFilterBuilder({
    required this.table,
    required this.tables,
    required this.mode,
    this.updateValues,
    this.predicates = const [],
    this.orderColumn,
    this.orderAscending = true,
    this.limitCount,
    this.shouldThrow = false,
  });

  bool _matches(Map<String, dynamic> row) => predicates.every((p) => p(row));

  Future<List<Map<String, dynamic>>> _execute() async {
    if (shouldThrow) {
      throw Exception('Simulated Supabase error');
    }
    final rows = tables.putIfAbsent(table, () => []);

    switch (mode) {
      case _QueryMode.insert:
        return <Map<String, dynamic>>[];
      case _QueryMode.select:
        final matched = rows
            .where(_matches)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (orderColumn != null) {
          matched.sort((a, b) {
            final av = a[orderColumn]?.toString() ?? '';
            final bv = b[orderColumn]?.toString() ?? '';
            return orderAscending ? av.compareTo(bv) : bv.compareTo(av);
          });
        }
        if (limitCount != null && matched.length > limitCount!) {
          return matched.sublist(0, limitCount!);
        }
        return matched;
      case _QueryMode.update:
        final updated = <Map<String, dynamic>>[];
        for (final row in rows) {
          if (_matches(row)) {
            row.addAll(updateValues ?? {});
            updated.add(Map<String, dynamic>.from(row));
          }
        }
        return updated;
      case _QueryMode.delete:
        final removed = <Map<String, dynamic>>[];
        rows.removeWhere((row) {
          final hit = _matches(row);
          if (hit) removed.add(Map<String, dynamic>.from(row));
          return hit;
        });
        return removed;
    }
  }

  _FullMockFilterBuilder _withPredicate(
    bool Function(Map<String, dynamic>) predicate,
  ) {
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: mode,
      updateValues: updateValues,
      predicates: [...predicates, predicate],
      orderColumn: orderColumn,
      orderAscending: orderAscending,
      limitCount: limitCount,
      shouldThrow: shouldThrow,
    );
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(
    String column,
    Object value,
  ) {
    return _withPredicate((row) => row[column] == value);
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> lt(
    String column,
    Object value,
  ) {
    return _withPredicate((row) {
      final raw = row[column];
      if (raw == null) return false;
      return raw.toString().compareTo(value.toString()) < 0;
    });
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> inFilter(
    String column,
    List values,
  ) {
    final set = values.toSet();
    return _withPredicate((row) => set.contains(row[column]));
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = true,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: mode,
      updateValues: updateValues,
      predicates: predicates,
      orderColumn: column,
      orderAscending: ascending,
      limitCount: limitCount,
      shouldThrow: shouldThrow,
    );
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> limit(
    int count, {
    String? referencedTable,
  }) {
    return _FullMockFilterBuilder(
      table: table,
      tables: tables,
      mode: mode,
      updateValues: updateValues,
      predicates: predicates,
      orderColumn: orderColumn,
      orderAscending: orderAscending,
      limitCount: count,
      shouldThrow: shouldThrow,
    );
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {
    Function? onError,
  }) =>
      _execute().then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(
    Function onError, {
    bool Function(Object error)? test,
  }) =>
      _execute().catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() => _execute().asStream();

  @override
  Future<List<Map<String, dynamic>>> timeout(
    Duration timeLimit, {
    FutureOr<List<Map<String, dynamic>>> Function()? onTimeout,
  }) =>
      _execute().timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(
    FutureOr<void> Function() action,
  ) =>
      _execute().whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User _makeUser(String id, {String? email, String? displayName}) => User(
      id: id,
      email: email,
      appMetadata: const {},
      userMetadata:
          displayName != null ? {'display_name': displayName} : const {},
      aud: 'authenticated',
      createdAt: '2026-12-01',
    );

void main() {
  const userA = '11111111-1111-4111-8111-111111111111';
  const userB = '22222222-2222-4222-8222-222222222222';
  const userC = '33333333-3333-4333-8333-333333333333';
  const groupId1 = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  const groupId2 = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GroupService.resetToDefaults();
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = true;
  });

  tearDown(() {
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = null;
  });

  group('Problem 1 — Study Groups real chat preview', () {
    testWidgets('shows honest empty state and omits Maya/Owl and fake Message box',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Calculus Crew — Chat'), findsOneWidget);
      expect(find.text('No messages yet. Tap to open the chat.'), findsOneWidget);
      expect(find.text('Maya: Did anyone solve Q4?'), findsNothing);
      expect(find.text('Owl: Hint — try the chain rule'), findsNothing);
      expect(find.text('Message…'), findsNothing);
    });

    testWidgets('shows real last 2 messages of first joined group and updates on group/message change',
        (tester) async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Alpha Group',
            'subject': 'Calculus',
            'description': 'First group',
            'created_by': userA,
            'is_public': true,
            'created_at': '2026-12-04T10:00:00Z',
          },
          {
            'id': groupId2,
            'name': 'Beta Group',
            'subject': 'Physics',
            'description': 'Second group',
            'created_by': userA,
            'is_public': true,
            'created_at': '2026-12-04T09:00:00Z',
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-04T10:00:00Z',
          },
          {
            'id': 'gm2',
            'group_id': groupId2,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-04T09:00:00Z',
          },
        ],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur'},
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA, email: 'amorgan@gmail.com');
      SupabaseService.instance.initializedForTesting = true;

      await GroupService.sendMessage(groupId: groupId1, content: 'First msg');
      await GroupService.sendMessage(groupId: groupId1, content: 'Second msg');
      await GroupService.sendMessage(groupId: groupId1, content: 'Third msg');
      await GroupService.sendMessage(groupId: groupId2, content: 'Beta hello');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Only the last 2 messages of Alpha Group are displayed (resolved via profile display_name)
      expect(find.text('Alpha Group — Chat'), findsOneWidget);
      expect(find.text('Arthur: First msg'), findsNothing);
      expect(find.text('Arthur: Second msg'), findsOneWidget);
      expect(find.text('Arthur: Third msg'), findsOneWidget);
      expect(find.text('Maya: Did anyone solve Q4?'), findsNothing);
      expect(find.text('Owl: Hint — try the chain rule'), findsNothing);
      expect(find.text('Message…'), findsNothing);

      // Leave Alpha Group via detail screen -> StudyGroupsScreen reloads to Beta Group preview
      await tester.tap(find.text('Alpha Group'));
      await tester.pumpAndSettle();

      final leaveBtn = find.ancestor(
        of: find.text('Leave Group'),
        matching: find.byWidgetPredicate((w) => w is OutlinedButton),
      );
      await tester.ensureVisible(leaveBtn);
      await tester.tap(leaveBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Leave'));
      await tester.pumpAndSettle();

      expect(find.text('Alpha Group'), findsNothing);
      expect(find.text('Beta Group — Chat'), findsOneWidget);
      expect(find.text('Arthur: Beta hello'), findsOneWidget);
    });
  });

  group('Problem 2 — Leave Group & Admin Succession', () {
    test('regular member leaving removes group from My Groups and member from list',
        () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Calc Squad',
            'subject': 'Calculus',
            'description': 'Test',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-01T10:00:00Z',
          },
          {
            'id': 'gm2',
            'group_id': groupId1,
            'user_id': userB,
            'role': 'member',
            'joined_at': '2026-12-01T11:00:00Z',
          },
        ],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur'},
          {'id': userB, 'display_name': 'Sadie'},
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userB);
      SupabaseService.instance.initializedForTesting = true;

      expect((await GroupService.getMyGroups()).length, 1);

      final preview = await GroupService.getLeaveGroupPreview(groupId1);
      expect(preview.isLastMember, isFalse);
      expect(preview.isOnlyAdmin, isFalse);

      await GroupService.leaveGroup(groupId1);

      expect(await GroupService.getMyGroups(), isEmpty);
      expect(tables['groups']!.length, 1);
      expect(tables['group_members']!.length, 1);
      expect(tables['group_members']!.first['user_id'], userA);
      expect(tables['group_members']!.first['role'], 'admin');

      final detail = await GroupService.getGroupDetail(groupId1);
      final members = detail['members'] as List<GroupMember>;
      expect(members.length, 1);
      expect(members.first.userId, userA);
      expect((detail['group'] as StudyGroup).memberCount, 1);
    });

    test('only admin leaving promotes earliest-joined remaining member to Admin',
        () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Physics Lab',
            'subject': 'Physics',
            'description': 'Test',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          // Inserted out of chronological order to prove joined_at ordering is used
          {
            'id': 'gm3',
            'group_id': groupId1,
            'user_id': userC,
            'role': 'member',
            'joined_at': '2026-12-03T12:00:00Z',
          },
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-01T08:00:00Z',
          },
          {
            'id': 'gm2',
            'group_id': groupId1,
            'user_id': userB,
            'role': 'member',
            'joined_at': '2026-12-02T09:00:00Z',
          },
        ],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur'},
          {'id': userB, 'display_name': 'Earliest Peer'},
          {'id': userC, 'display_name': 'Later Peer'},
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      final preview = await GroupService.getLeaveGroupPreview(groupId1);
      expect(preview.isLastMember, isFalse);
      expect(preview.isOnlyAdmin, isTrue);
      expect(preview.nextAdminUserId, userB);
      expect(preview.nextAdminName, 'Earliest Peer');

      await GroupService.leaveGroup(groupId1);

      // Next load shows Earliest Peer as Admin, Later Peer as Member, and Arthur gone
      final detail = await GroupService.getGroupDetail(groupId1);
      final members = detail['members'] as List<GroupMember>;
      expect(members.length, 2);
      expect(members.any((m) => m.userId == userA), isFalse);
      expect(members.first.userId, userB);
      expect(members.first.role, 'Admin');
      expect(members[1].userId, userC);
      expect(members[1].role, 'Member');
    });

    test('admin leaving when another admin remains promotes nobody', () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Co-Admin Group',
            'subject': 'History',
            'description': 'Test',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-01T08:00:00Z',
          },
          {
            'id': 'gm2',
            'group_id': groupId1,
            'user_id': userB,
            'role': 'member',
            'joined_at': '2026-12-01T09:00:00Z',
          },
          {
            'id': 'gm3',
            'group_id': groupId1,
            'user_id': userC,
            'role': 'admin',
            'joined_at': '2026-12-02T10:00:00Z',
          },
        ],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur'},
          {'id': userB, 'display_name': 'Member B'},
          {'id': userC, 'display_name': 'Co-Admin C'},
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      final preview = await GroupService.getLeaveGroupPreview(groupId1);
      expect(preview.isLastMember, isFalse);
      expect(preview.isOnlyAdmin, isFalse);

      await GroupService.leaveGroup(groupId1);

      final detail = await GroupService.getGroupDetail(groupId1);
      final members = detail['members'] as List<GroupMember>;
      expect(members.length, 2);
      expect(members.firstWhere((m) => m.userId == userC).role, 'Admin');
      expect(members.firstWhere((m) => m.userId == userB).role, 'Member');
    });

    test('last member leaving deletes group_challenges, group_members, and the group row',
        () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('studynest_group_messages_$groupId1', '[]');
      await prefs.setString('group_challenges_$groupId1', '[]');

      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Solo Group',
            'subject': 'Biology',
            'description': 'Test',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-01T08:00:00Z',
          },
        ],
        'group_challenges': [
          {
            'id': 'ch1',
            'group_id': groupId1,
            'title': 'Cell Quiz',
          },
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      final preview = await GroupService.getLeaveGroupPreview(groupId1);
      expect(preview.isLastMember, isTrue);

      await GroupService.leaveGroup(groupId1);

      expect(tables['groups'], isEmpty);
      expect(tables['group_members'], isEmpty);
      expect(tables['group_challenges'], isEmpty);
      expect(await GroupService.getMyGroups(), isEmpty);
      expect(prefs.containsKey('studynest_group_messages_$groupId1'), isFalse);
      expect(prefs.containsKey('group_challenges_$groupId1'), isFalse);
    });

    test('guest leaving removes the local group', () async {
      final created = await GroupService.createGroup(
        name: 'Guest Local Group',
        subject: 'History',
        description: 'Temp',
      );
      expect((await GroupService.getMyGroups()).any((g) => g.id == created.id),
          isTrue);

      await GroupService.leaveGroup(created.id);

      expect((await GroupService.getMyGroups()).any((g) => g.id == created.id),
          isFalse);
      expect(
        (await GroupService.getDiscoverGroups()).any((g) => g.id == created.id),
        isFalse,
      );
    });

    testWidgets(
        'GroupDetailScreen shows Leave Group only when joined and renders consequence dialogs',
        (tester) async {
      const unjoinedGroup = StudyGroup(
        id: 'group_history_buffs',
        name: 'History Buffs',
        subject: 'History',
        description: 'Public group',
        isJoined: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupDetailScreen(group: unjoinedGroup),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Leave Group'), findsNothing);
      expect(
        find.ancestor(
          of: find.text('Join Group'),
          matching: find.byWidgetPredicate((w) => w is ElevatedButton),
        ),
        findsOneWidget,
      );

      // Joined only-admin group with next admin Sadie Adler
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Riders',
            'subject': 'History',
            'description': 'Trail review',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-01T08:00:00Z',
          },
          {
            'id': 'gm2',
            'group_id': groupId1,
            'user_id': userB,
            'role': 'member',
            'joined_at': '2026-12-01T09:00:00Z',
          },
        ],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur Morgan'},
          {'id': userB, 'display_name': 'Sadie Adler'},
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      const joinedGroup = StudyGroup(
        id: groupId1,
        name: 'Riders',
        subject: 'History',
        description: 'Trail review',
        createdBy: userA,
        memberCount: 2,
        isJoined: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: GroupDetailScreen(
            key: const ValueKey('joined_riders'),
            group: joinedGroup,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final leaveBtn = find.ancestor(
        of: find.text('Leave Group'),
        matching: find.byWidgetPredicate((w) => w is OutlinedButton),
      );
      expect(leaveBtn, findsOneWidget);
      await tester.ensureVisible(leaveBtn);
      await tester.tap(leaveBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('You are the admin. Sadie Adler will become the new admin.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      // Switch to regular member leaving
      SupabaseService.instance.mockCurrentUser = _makeUser(userB);
      await tester.tap(leaveBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('You will leave Riders and it will disappear from My Groups.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      // Switch to last member leaving scenario
      tables['group_members']!.removeWhere((m) => m['user_id'] == userB);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      await tester.tap(leaveBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('You are the last member. Leaving will delete the group.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Leave'));
      await tester.pumpAndSettle();
      expect(tables['groups'], isEmpty);
    });
  });

  group('Problem 3 — Group Invites Inbox, Supabase Source & Guards', () {
    test('inviter inbox does not contain sent invite; invitee inbox receives it from Supabase with display name',
        () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Quantum Study',
            'subject': 'Physics',
            'description': 'Study',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
            'joined_at': '2026-12-01T08:00:00Z',
          },
        ],
        'group_invites': [],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur Morgan'},
          {'id': userB, 'display_name': 'Sadie Adler'},
        ],
      };

      // Inviter (userA) sends invite to userB
      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser =
          _makeUser(userA, email: 'amorgan@gmail.com');
      SupabaseService.instance.initializedForTesting = true;

      await GroupService.inviteUser(
        groupId: groupId1,
        groupName: 'Quantum Study',
        inviteeId: userB,
        inviteeName: 'Sadie Adler',
      );

      // Inviter inbox must be empty
      expect(await GroupService.getPendingInvites(), isEmpty);

      // Simulate invitee signing in on a fresh device (empty SharedPreferences)
      SharedPreferences.setMockInitialValues({});
      SupabaseService.instance.mockCurrentUser =
          _makeUser(userB, email: 'sadie@gmail.com');

      final inviteeInbox = await GroupService.getPendingInvites();
      expect(inviteeInbox.length, 1);
      expect(inviteeInbox.first.groupName, 'Quantum Study');
      expect(inviteeInbox.first.inviterId, userA);
      expect(inviteeInbox.first.inviteeId, userB);
      expect(inviteeInbox.first.inviterName, 'Arthur Morgan');
      expect(inviteeInbox.first.inviterName.contains('@'), isFalse);
    });

    test('inviteUser guards reject self-invite, existing member, and duplicate pending invite',
        () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId1,
            'name': 'Quantum Study',
            'subject': 'Physics',
            'description': 'Study',
            'created_by': userA,
            'is_public': true,
          },
        ],
        'group_members': [
          {
            'id': 'gm1',
            'group_id': groupId1,
            'user_id': userA,
            'role': 'admin',
          },
          {
            'id': 'gm2',
            'group_id': groupId1,
            'user_id': userB,
            'role': 'member',
          },
        ],
        'group_invites': [],
        'profiles': [
          {'id': userA, 'display_name': 'Arthur Morgan'},
        ],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await expectLater(
        GroupService.inviteUser(
          groupId: groupId1,
          groupName: 'Quantum Study',
          inviteeId: userA,
          inviteeName: 'Arthur Morgan',
        ),
        throwsA(
          isA<GroupActionException>().having(
            (e) => e.message,
            'message',
            'You cannot invite yourself.',
          ),
        ),
      );

      await expectLater(
        GroupService.inviteUser(
          groupId: groupId1,
          groupName: 'Quantum Study',
          inviteeId: userB,
          inviteeName: 'Sadie Adler',
        ),
        throwsA(
          isA<GroupActionException>().having(
            (e) => e.message,
            'message',
            'Sadie Adler is already in this group.',
          ),
        ),
      );

      // First invite to userC succeeds
      await GroupService.inviteUser(
        groupId: groupId1,
        groupName: 'Quantum Study',
        inviteeId: userC,
        inviteeName: 'Charles Smith',
      );

      // Duplicate pending invite to userC fails
      await expectLater(
        GroupService.inviteUser(
          groupId: groupId1,
          groupName: 'Quantum Study',
          inviteeId: userC,
          inviteeName: 'Charles Smith',
        ),
        throwsA(
          isA<GroupActionException>().having(
            (e) => e.message,
            'message',
            'An invite is already waiting for Charles Smith.',
          ),
        ),
      );
    });

    test('respondToInvite refuses accept and decline for invite not addressed to current user',
        () async {
      const foreignInviteId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
      final tables = <String, List<Map<String, dynamic>>>{
        'group_invites': [
          {
            'id': foreignInviteId,
            'group_id': groupId1,
            'inviter_id': userA,
            'invitee_id': userB,
            'status': 'pending',
            'created_at': '2026-12-04T10:00:00Z',
          },
        ],
        'group_members': [],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      for (final accept in [true, false]) {
        await expectLater(
          GroupService.respondToInvite(
            inviteId: foreignInviteId,
            accept: accept,
          ),
          throwsA(
            isA<GroupActionException>().having(
              (e) => e.message,
              'message',
              'This invite was not sent to you.',
            ),
          ),
        );
      }
      expect(tables['group_invites']!.first['status'], 'pending');
      expect(tables['group_members'], isEmpty);
    });

    test('inviterName falls back from profile to prefs to email prefix and never stores full email',
        () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'group_invites': [],
        'group_members': [],
        'profiles': [],
      };

      SupabaseService.instance.mockClient =
          _FullMockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser =
          _makeUser(userA, email: 'amorgan@gmail.com');
      SupabaseService.instance.initializedForTesting = true;

      await GroupService.inviteUser(
        groupId: groupId1,
        groupName: 'Study',
        inviteeId: userB,
        inviteeName: 'Sadie',
      );

      final prefs = await SharedPreferences.getInstance();
      final saved =
          jsonDecode(prefs.getString('studynest_group_invites')!) as List;
      expect(saved.first['inviter_name'], 'amorgan');

      // Existing email-like stored inviterName displays only prefix before @
      await prefs.setString(
        'studynest_group_invites',
        jsonEncode([
          GroupInvite(
            id: 'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
            groupId: groupId1,
            groupName: 'Study',
            inviterId: userB,
            inviterName: 'sadie.adler@gmail.com',
            inviteeId: userA,
            status: 'pending',
            createdAt: DateTime.utc(2026, 12, 4),
          ).toJson(),
          // Self-invite should be cleaned up automatically
          GroupInvite(
            id: 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
            groupId: groupId1,
            groupName: 'Self Study',
            inviterId: userA,
            inviterName: 'Arthur',
            inviteeId: userA,
            status: 'pending',
            createdAt: DateTime.utc(2026, 12, 4),
          ).toJson(),
        ]),
      );

      final inbox = await GroupService.getPendingInvites();
      expect(inbox.length, 1);
      expect(inbox.first.inviterName, 'sadie.adler');

      // Verify self-invite was cleaned up in storage
      final cleaned =
          jsonDecode(prefs.getString('studynest_group_invites')!) as List;
      expect(cleaned.length, 1);
    });

    test('offline signed-in getPendingInvites returns local invites without crashing and local wins on id conflict',
        () async {
      const sharedId = 'ffffffff-ffff-4fff-8fff-ffffffffffff';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'studynest_group_invites',
        jsonEncode([
          GroupInvite(
            id: sharedId,
            groupId: groupId1,
            groupName: 'Local Group Title',
            inviterId: userB,
            inviterName: 'Local Sadie',
            inviteeId: userA,
            status: 'pending',
            createdAt: DateTime.utc(2026, 12, 4),
          ).toJson(),
        ]),
      );

      // First test online dedupe: local wins on conflict
      SupabaseService.instance.mockClient = _FullMockSupabaseClient(
        tables: {
          'group_invites': [
            {
              'id': sharedId,
              'group_id': groupId1,
              'group_name': 'Remote Group Title',
              'inviter_id': userB,
              'inviter_name': 'Remote Sadie',
              'invitee_id': userA,
              'status': 'pending',
              'created_at': '2026-12-04T10:00:00Z',
            },
          ],
        },
      );
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      final onlineMerged = await GroupService.getPendingInvites();
      expect(onlineMerged.length, 1);
      expect(onlineMerged.first.groupName, 'Local Group Title');
      expect(onlineMerged.first.inviterName, 'Local Sadie');

      // Now simulate failing Supabase query (offline) -> still returns local list without crashing
      SupabaseService.instance.mockClient = _FullMockSupabaseClient(
        tables: const {},
        failingSelectTables: {'group_invites'},
      );
      final offlineList = await GroupService.getPendingInvites();
      expect(offlineList.length, 1);
      expect(offlineList.first.groupName, 'Local Group Title');
    });

    testWidgets(
        'FindUsersScreen shows guard error SnackBar and GroupInvitesScreen formats email inviterName',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'studynest_group_invites',
        jsonEncode([
          GroupInvite(
            id: '99999999-9999-4999-8999-999999999999',
            groupId: 'group_history_buffs',
            groupName: 'History Buffs',
            inviterId: 'user_maya',
            inviterName: 'amorgan@gmail.com',
            inviteeId: 'current_user',
            status: 'pending',
            createdAt: DateTime.utc(2026, 12, 4),
          ).toJson(),
        ]),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupInvitesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Invited by amorgan'), findsOneWidget);
      expect(find.textContaining('@gmail.com'), findsNothing);

      // FindUsersScreen duplicate invite shows error SnackBar
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FindUsersScreen(
            groupId: 'group_calc_crew',
            groupName: 'Calculus Crew',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await GroupService.inviteUser(
        groupId: 'group_calc_crew',
        groupName: 'Calculus Crew',
        inviteeId: 'user_maya',
        inviteeName: 'Maya Santos',
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'Invite').first);
      await tester.pumpAndSettle();

      expect(
        find.text('An invite is already waiting for Maya Santos.'),
        findsOneWidget,
      );
    });
  });
}
