import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/models/group_member.dart';
import 'package:study_nest/models/group_message.dart';
import 'package:study_nest/screens/groups/create_group_screen.dart';
import 'package:study_nest/screens/groups/group_chat_screen.dart';
import 'package:study_nest/screens/groups/group_detail_screen.dart';
import 'package:study_nest/services/group_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/supabase_service.dart';

class _MockSupabaseClient implements SupabaseClient {
  final Map<String, List<Map<String, dynamic>>> tables;
  final Set<String> failingSelectTables;

  _MockSupabaseClient({
    required this.tables,
    this.failingSelectTables = const {},
  });

  @override
  SupabaseQueryBuilder from(String table) {
    return _MockTableBuilder(
      table: table,
      tables: tables,
      failSelect: failingSelectTables.contains(table),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockTableBuilder implements SupabaseQueryBuilder {
  final String table;
  final Map<String, List<Map<String, dynamic>>> tables;
  final bool failSelect;

  _MockTableBuilder({
    required this.table,
    required this.tables,
    required this.failSelect,
  });

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) {
    if (failSelect) {
      return _MockFilterBuilder(null, shouldThrow: true);
    }
    final copy = (tables[table] ?? []).map((e) => Map<String, dynamic>.from(e)).toList();
    return _MockFilterBuilder(copy);
  }

  @override
  PostgrestFilterBuilder insert(dynamic values, {bool defaultToNull = true}) {
    final list = tables.putIfAbsent(table, () => []);
    if (values is List) {
      list.addAll(values.map((e) => Map<String, dynamic>.from(e as Map)));
    } else if (values is Map) {
      list.add(Map<String, dynamic>.from(values));
    }
    return _MockFilterBuilder([]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockFilterBuilder implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>>? data;
  final bool shouldThrow;

  _MockFilterBuilder(this.data, {this.shouldThrow = false});

  Future<List<Map<String, dynamic>>> get _future => shouldThrow
      ? Future<List<Map<String, dynamic>>>.error(Exception('Simulated Supabase error'))
      : Future<List<Map<String, dynamic>>>.value(data ?? <Map<String, dynamic>>[]);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(String column, Object value) {
    if (shouldThrow) return _MockFilterBuilder(null, shouldThrow: true);
    final filtered = (data ?? []).where((row) => row[column] == value).toList();
    return _MockFilterBuilder(filtered);
  }

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> inFilter(String column, List values) {
    if (shouldThrow) return _MockFilterBuilder(null, shouldThrow: true);
    final set = values.toSet();
    final filtered = (data ?? []).where((row) => set.contains(row[column])).toList();
    return _MockFilterBuilder(filtered);
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = true,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    if (shouldThrow) return _MockTransformBuilder(null, shouldThrow: true);
    return _MockTransformBuilder(data ?? <Map<String, dynamic>>[]);
  }

  @override
  Future<R> then<R>(FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {Function? onError}) =>
      _future.then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(Function onError, {bool Function(Object error)? test}) =>
      _future.catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() =>
      shouldThrow ? Stream.error(Exception('Simulated Supabase error')) : Stream.value(data ?? []);

  @override
  Future<List<Map<String, dynamic>>> timeout(Duration timeLimit, {FutureOr<List<Map<String, dynamic>>> Function()? onTimeout}) =>
      _future.timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(FutureOr<void> Function() action) =>
      _future.whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockTransformBuilder implements PostgrestTransformBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>>? data;
  final bool shouldThrow;

  _MockTransformBuilder(this.data, {this.shouldThrow = false});

  Future<List<Map<String, dynamic>>> get _future => shouldThrow
      ? Future<List<Map<String, dynamic>>>.error(Exception('Simulated Supabase error'))
      : Future<List<Map<String, dynamic>>>.value(data ?? <Map<String, dynamic>>[]);

  @override
  Future<R> then<R>(FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {Function? onError}) =>
      _future.then(onValue, onError: onError);

  @override
  Future<List<Map<String, dynamic>>> catchError(Function onError, {bool Function(Object error)? test}) =>
      _future.catchError(onError, test: test);

  @override
  Stream<List<Map<String, dynamic>>> asStream() =>
      shouldThrow ? Stream.error(Exception('Simulated Supabase error')) : Stream.value(data ?? []);

  @override
  Future<List<Map<String, dynamic>>> timeout(Duration timeLimit, {FutureOr<List<Map<String, dynamic>>> Function()? onTimeout}) =>
      _future.timeout(timeLimit, onTimeout: onTimeout);

  @override
  Future<List<Map<String, dynamic>>> whenComplete(FutureOr<void> Function() action) =>
      _future.whenComplete(action);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const creatorId = '00000000-0000-4000-8000-000000000001';
  const peerId = '00000000-0000-4000-8000-000000000002';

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

  group('Real group creation & members (signed-in)', () {
    test('fresh created group shows only creator as Admin from profiles and omits seed members', () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [],
        'group_members': [],
        'profiles': [
          {'id': creatorId, 'display_name': 'Alvin Legarbes'},
        ],
      };

      SupabaseService.instance.mockClient = _MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = const User(
        id: creatorId,
        email: 'alvin@example.com',
        appMetadata: {},
        userMetadata: {'display_name': 'Alvin Legarbes'},
        aud: 'authenticated',
        createdAt: '2026-12-01',
      );
      SupabaseService.instance.initializedForTesting = true;

      final created = await GroupService.createGroup(
        name: 'Linear Algebra Lab',
        subject: 'Calculus',
        description: 'Eigenvalues and matrices',
      );

      final myGroups = await GroupService.getMyGroups();
      expect(myGroups.any((g) => g.id == created.id && g.name == 'Linear Algebra Lab'), isTrue);
      expect(myGroups.firstWhere((g) => g.id == created.id).memberCount, 1);

      final detail = await GroupService.getGroupDetail(created.id);
      final members = detail['members'] as List<GroupMember>;
      final messages = detail['messages'] as List<GroupMessage>;

      expect(members.length, 1);
      expect(members.first.userId, creatorId);
      expect(members.first.groupId, created.id);
      expect(members.first.name, 'Alvin Legarbes');
      expect(members.first.role, 'Admin');
      expect(members.any((m) => m.name == 'Maya Santos' || m.name == 'Jonas Reyes' || m.name == 'Sofia Cruz'), isFalse);
      expect(messages, isEmpty);
    });

    test('multi-member signed-in group maps admin/member roles and falls back to userId prefix when profile missing', () async {
      const groupId = '11111111-1111-4111-8111-111111111111';
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId,
            'name': 'Biology Honors',
            'subject': 'Biology',
            'description': 'Cell review',
            'created_by': creatorId,
            'is_public': true,
          },
        ],
        'group_members': [
          {'id': 'gm2', 'group_id': groupId, 'user_id': peerId, 'role': 'member'},
          {'id': 'gm1', 'group_id': groupId, 'user_id': creatorId, 'role': 'admin'},
        ],
        'profiles': [
          {'id': creatorId, 'display_name': 'Alvin Legarbes'},
          // peerId intentionally omitted to verify userId prefix fallback
        ],
      };

      SupabaseService.instance.mockClient = _MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = const User(
        id: creatorId,
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-12-01',
      );
      SupabaseService.instance.initializedForTesting = true;

      final detail = await GroupService.getGroupDetail(groupId);
      final members = detail['members'] as List<GroupMember>;

      expect(members.length, 2);
      // Admin sorted first
      expect(members[0].userId, creatorId);
      expect(members[0].name, 'Alvin Legarbes');
      expect(members[0].role, 'Admin');

      expect(members[1].userId, peerId);
      expect(members[1].name, peerId.substring(0, 8));
      expect(members[1].role, 'Member');
    });

    test('creator always appears as Admin even when group_members query returns empty', () async {
      const groupId = '22222222-2222-4222-8222-222222222222';
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {
            'id': groupId,
            'name': 'Fallback Test Group',
            'subject': 'Physics',
            'description': 'Empty members row check',
            'created_by': creatorId,
            'is_public': true,
          },
        ],
        'group_members': [],
        'profiles': [
          {'id': creatorId, 'display_name': 'Alvin Legarbes'},
        ],
      };

      SupabaseService.instance.mockClient = _MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = const User(
        id: creatorId,
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-12-01',
      );
      SupabaseService.instance.initializedForTesting = true;

      final detail = await GroupService.getGroupDetail(groupId);
      final members = detail['members'] as List<GroupMember>;

      expect(members.length, 1);
      expect(members.first.userId, creatorId);
      expect(members.first.name, 'Alvin Legarbes');
      expect(members.first.role, 'Admin');
    });

    test('signed-in user never sees the 4 guest seed groups even on offline fallback', () async {
      // Seed cache from a prior guest session
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'studynest_all_groups',
        jsonEncode(GroupService.defaultGroups.map((g) => g.toJson()).toList()),
      );

      SupabaseService.instance.mockClient = _MockSupabaseClient(
        tables: {},
        failingSelectTables: {'groups'},
      );
      SupabaseService.instance.mockCurrentUser = const User(
        id: creatorId,
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '2026-12-01',
      );
      SupabaseService.instance.initializedForTesting = true;

      final myGroups = await GroupService.getMyGroups();
      final discover = await GroupService.getDiscoverGroups();

      expect(myGroups, isEmpty);
      expect(discover, isEmpty);
    });
  });

  group('Real group creation & members (guest)', () {
    test('guest created group appears in My Groups and shows only You (or local display name) as Admin', () async {
      final created = await GroupService.createGroup(
        name: 'Guest Physics Club',
        subject: 'Physics',
        description: 'Kinematics review',
      );

      final myGroups = await GroupService.getMyGroups();
      expect(myGroups.any((g) => g.id == created.id && g.name == 'Guest Physics Club'), isTrue);
      expect(myGroups.firstWhere((g) => g.id == created.id).memberCount, 1);

      // Without user_display_name set -> 'You'
      var detail = await GroupService.getGroupDetail(created.id);
      var members = detail['members'] as List<GroupMember>;
      expect(members.length, 1);
      expect(members.first.name, 'You');
      expect(members.first.role, 'Admin');
      expect(members.any((m) => m.name == 'Maya Santos' || m.name == 'Jonas Reyes' || m.name == 'Sofia Cruz'), isFalse);

      // With user_display_name set -> uses local display name
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_display_name', 'Alex Guest');
      detail = await GroupService.getGroupDetail(created.id);
      members = detail['members'] as List<GroupMember>;
      expect(members.length, 1);
      expect(members.first.name, 'Alex Guest');
      expect(members.first.role, 'Admin');
    });
  });

  group('Empty chat & legacy seed message cleanup', () {
    test('new group returns zero messages and stores nothing in SharedPreferences', () async {
      const groupId = 'brand_new_group_123';
      final msgs = await GroupService.getGroupMessages(groupId);
      expect(msgs, isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('studynest_group_messages_$groupId'), isFalse);
    });

    test('one-time cleanup drops exactly the 3 seed messages while keeping real messages', () async {
      const groupId = 'group_with_legacy_seed';
      final prefs = await SharedPreferences.getInstance();
      final stored = [
        GroupMessage(
          id: 'msg_1',
          groupId: groupId,
          senderId: 'user_maya',
          senderName: 'Maya',
          content: 'Did anyone solve Q4 on the derivative of x²?',
          createdAt: DateTime.utc(2026, 12, 1, 10, 0),
        ).toJson(),
        GroupMessage(
          id: 'msg_2',
          groupId: groupId,
          senderId: 'owl_bot',
          senderName: 'Owl (Study Buddy)',
          content: 'Hint: Use the power rule!',
          createdAt: DateTime.utc(2026, 12, 1, 10, 1),
          isOwl: true,
        ).toJson(),
        GroupMessage(
          id: 'msg_3',
          groupId: groupId,
          senderId: 'user_lucas',
          senderName: 'Lucas',
          content: 'Thanks Owl',
          createdAt: DateTime.utc(2026, 12, 1, 10, 2),
        ).toJson(),
        GroupMessage(
          id: 'msg_1733300000000',
          groupId: groupId,
          senderId: 'real_student_id',
          senderName: 'Alvin',
          content: 'Real study question here',
          createdAt: DateTime.utc(2026, 12, 4, 12, 0),
        ).toJson(),
        // Edge case: msg_1 id from a non-seed sender should be kept
        GroupMessage(
          id: 'msg_1',
          groupId: groupId,
          senderId: 'real_student_id',
          senderName: 'Alvin',
          content: 'Should not be dropped',
          createdAt: DateTime.utc(2026, 12, 4, 12, 5),
        ).toJson(),
      ];

      await prefs.setString('studynest_group_messages_$groupId', jsonEncode(stored));

      final loaded = await GroupService.getGroupMessages(groupId);
      expect(loaded.length, 2);
      expect(loaded[0].content, 'Real study question here');
      expect(loaded[1].content, 'Should not be dropped');

      // Persisted cleaned list back to SharedPreferences
      final savedAgain = await GroupService.getGroupMessages(groupId);
      expect(savedAgain.length, 2);
    });
  });

  group('UI end-to-end Create -> Detail -> Chat flow', () {
    testWidgets('Guest create group shows only You (Admin), empty chat, and persists sent message', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const MaterialApp(home: CreateGroupScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Geometry Lab');
      await tester.enterText(find.byType(TextField).at(1), 'Triangles and proofs');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Group'));
      await tester.pumpAndSettle();

      // Now on GroupDetailScreen
      expect(find.byType(GroupDetailScreen), findsOneWidget);
      expect(find.text('Members (1)'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Maya Santos'), findsNothing);
      expect(find.text('Jonas Reyes'), findsNothing);
      expect(find.text('Sofia Cruz'), findsNothing);
      expect(find.text('No messages yet. Tap to start the conversation!'), findsOneWidget);

      // Open GroupChatScreen
      await tester.tap(find.text('Open Group Chat'));
      await tester.pumpAndSettle();
      // Let the "Created ..." SnackBar finish dismissing so the bottom send button is unobstructed
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(GroupChatScreen), findsOneWidget);
      expect(find.text('No messages yet — say hello to start the discussion.'), findsOneWidget);

      // Send a message
      await tester.enterText(find.byType(TextField), 'Hello Geometry Lab!');
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await tester.pumpAndSettle();

      expect(find.text('Hello Geometry Lab!'), findsOneWidget);
      expect(find.text('No messages yet — say hello to start the discussion.'), findsNothing);
    });

    testWidgets('Signed-in create group shows only signed-in user as Admin and empty chat', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [],
        'group_members': [],
        'profiles': [
          {'id': creatorId, 'display_name': 'Alvin Legarbes'},
        ],
      };

      SupabaseService.instance.mockClient = _MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = const User(
        id: creatorId,
        email: 'alvin@example.com',
        appMetadata: {},
        userMetadata: {'display_name': 'Alvin Legarbes'},
        aud: 'authenticated',
        createdAt: '2026-12-01',
      );
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(const MaterialApp(home: CreateGroupScreen()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Signed-In Study Squad');
      await tester.enterText(find.byType(TextField).at(1), 'Real member check');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Group'));
      await tester.pumpAndSettle();

      expect(find.byType(GroupDetailScreen), findsOneWidget);
      expect(find.text('Members (1)'), findsOneWidget);
      expect(find.text('Alvin Legarbes'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Maya Santos'), findsNothing);
      expect(find.text('Jonas Reyes'), findsNothing);
      expect(find.text('Sofia Cruz'), findsNothing);

      await tester.tap(find.text('Open Group Chat'));
      await tester.pumpAndSettle();
      expect(find.text('No messages yet — say hello to start the discussion.'), findsOneWidget);
    });
  });
}
