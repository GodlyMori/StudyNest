import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_nest/models/group_invite.dart';
import 'package:study_nest/models/group_message.dart';
import 'package:study_nest/models/study_group.dart';
import 'package:study_nest/screens/groups/find_users_screen.dart';
import 'package:study_nest/screens/groups/group_chat_screen.dart';
import 'package:study_nest/screens/groups/group_detail_screen.dart';
import 'package:study_nest/screens/groups/group_invites_screen.dart';
import 'package:study_nest/screens/groups/study_groups_screen.dart';
import 'package:study_nest/services/group_extras_service.dart';
import 'package:study_nest/services/group_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/services/supabase_service.dart';
import 'package:study_nest/theme/app_theme.dart';

class _MockPostgresChangePayload implements PostgresChangePayload {
  @override
  final Map<String, dynamic> newRecord;

  _MockPostgresChangePayload(this.newRecord);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockRealtimeChannel implements RealtimeChannel {
  final String name;
  void Function(PostgresChangePayload payload)? _callback;

  _MockRealtimeChannel(this.name);

  void emitInsert(Map<String, dynamic> row) {
    _callback?.call(_MockPostgresChangePayload(row));
  }

  @override
  RealtimeChannel onPostgresChanges({
    required PostgresChangeEvent event,
    String? schema,
    String? table,
    PostgresChangeFilter? filter,
    List<PostgresChangeFilter>? filters,
    List<String>? select,
    required void Function(PostgresChangePayload payload) callback,
  }) {
    _callback = callback;
    return this;
  }

  @override
  RealtimeChannel subscribe([
    void Function(RealtimeSubscribeStatus status, Object? error)? callback,
    Duration? timeout,
  ]) {
    callback?.call(RealtimeSubscribeStatus.subscribed, null);
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Batch4MockSupabaseClient implements SupabaseClient {
  final Map<String, List<Map<String, dynamic>>> tables;
  final Set<String> failingInsertTables;
  final List<String> operationLog = [];
  final List<String> createdChannels = [];
  final List<String> removedChannels = [];
  final Map<String, _MockRealtimeChannel> channelsByTopic = {};
  bool simulateDuplicateOnGroupMembersInsert = false;

  _Batch4MockSupabaseClient({
    required this.tables,
    this.failingInsertTables = const {},
  });

  @override
  SupabaseQueryBuilder from(String table) {
    return _Batch4MockTableBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      failInsert: failingInsertTables.contains(table),
      simulateDuplicateInsert:
          simulateDuplicateOnGroupMembersInsert && table == 'group_members',
    );
  }

  @override
  RealtimeChannel channel(
    String topic, {
    RealtimeChannelConfig opts = const RealtimeChannelConfig(),
  }) {
    createdChannels.add(topic);
    final ch = _MockRealtimeChannel(topic);
    channelsByTopic[topic] = ch;
    return ch;
  }

  @override
  Future<String> removeChannel(RealtimeChannel channel) async {
    if (channel is _MockRealtimeChannel) {
      removedChannels.add(channel.name);
      channelsByTopic.remove(channel.name);
    }
    return 'ok';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Batch4MockTableBuilder implements SupabaseQueryBuilder {
  final String table;
  final Map<String, List<Map<String, dynamic>>> tables;
  final List<String> operationLog;
  final bool failInsert;
  final bool simulateDuplicateInsert;

  _Batch4MockTableBuilder({
    required this.table,
    required this.tables,
    required this.operationLog,
    required this.failInsert,
    required this.simulateDuplicateInsert,
  });

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([String? columns]) {
    operationLog.add('select:$table');
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: _Batch4QueryMode.select,
    );
  }

  @override
  PostgrestFilterBuilder insert(dynamic values, {bool defaultToNull = true}) {
    operationLog.add('insert:$table');
    if (simulateDuplicateInsert) {
      return _Batch4MockFilterBuilder(
        table: table,
        tables: tables,
        operationLog: operationLog,
        mode: _Batch4QueryMode.insert,
        errorToThrow: const PostgrestException(
          message: 'duplicate key value violates unique constraint',
          code: '23505',
        ),
      );
    }
    if (failInsert) {
      return _Batch4MockFilterBuilder(
        table: table,
        tables: tables,
        operationLog: operationLog,
        mode: _Batch4QueryMode.insert,
        shouldThrow: true,
      );
    }
    final list = tables.putIfAbsent(table, () => []);
    if (values is List) {
      list.addAll(values.map((e) => Map<String, dynamic>.from(e as Map)));
    } else if (values is Map) {
      list.add(Map<String, dynamic>.from(values));
    }
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: _Batch4QueryMode.insert,
    );
  }

  @override
  PostgrestFilterBuilder update(Map values, {bool defaultToNull = true}) {
    operationLog.add('update:$table');
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: _Batch4QueryMode.update,
      updateValues: Map<String, dynamic>.from(values),
    );
  }

  @override
  PostgrestFilterBuilder delete() {
    operationLog.add('delete:$table');
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: _Batch4QueryMode.delete,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

enum _Batch4QueryMode { select, insert, update, delete }

class _Batch4MockFilterBuilder
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final String table;
  final Map<String, List<Map<String, dynamic>>> tables;
  final List<String> operationLog;
  final _Batch4QueryMode mode;
  final Map<String, dynamic>? updateValues;
  final List<bool Function(Map<String, dynamic>)> predicates;
  final String? orderColumn;
  final bool orderAscending;
  final int? limitCount;
  final bool shouldThrow;
  final Object? errorToThrow;

  _Batch4MockFilterBuilder({
    required this.table,
    required this.tables,
    required this.operationLog,
    required this.mode,
    this.updateValues,
    this.predicates = const [],
    this.orderColumn,
    this.orderAscending = true,
    this.limitCount,
    this.shouldThrow = false,
    this.errorToThrow,
  });

  bool _matches(Map<String, dynamic> row) => predicates.every((p) => p(row));

  Future<List<Map<String, dynamic>>> _execute() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    if (shouldThrow) {
      throw Exception('Simulated Supabase failure on $table');
    }
    final rows = tables.putIfAbsent(table, () => []);
    switch (mode) {
      case _Batch4QueryMode.insert:
        return <Map<String, dynamic>>[];
      case _Batch4QueryMode.select:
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
      case _Batch4QueryMode.update:
        final updated = <Map<String, dynamic>>[];
        for (final row in rows) {
          if (_matches(row)) {
            row.addAll(updateValues ?? {});
            updated.add(Map<String, dynamic>.from(row));
          }
        }
        return updated;
      case _Batch4QueryMode.delete:
        final removed = <Map<String, dynamic>>[];
        rows.removeWhere((row) {
          final hit = _matches(row);
          if (hit) removed.add(Map<String, dynamic>.from(row));
          return hit;
        });
        return removed;
    }
  }

  _Batch4MockFilterBuilder _withPredicate(
    bool Function(Map<String, dynamic>) predicate,
  ) {
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: mode,
      updateValues: updateValues,
      predicates: [...predicates, predicate],
      orderColumn: orderColumn,
      orderAscending: orderAscending,
      limitCount: limitCount,
      shouldThrow: shouldThrow,
      errorToThrow: errorToThrow,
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
  PostgrestFilterBuilder<List<Map<String, dynamic>>> ilike(
    String column,
    String pattern,
  ) {
    final needle = pattern.replaceAll('%', '').toLowerCase();
    return _withPredicate((row) {
      final raw = row[column]?.toString().toLowerCase() ?? '';
      return raw.contains(needle);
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
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: mode,
      updateValues: updateValues,
      predicates: predicates,
      orderColumn: column,
      orderAscending: ascending,
      limitCount: limitCount,
      shouldThrow: shouldThrow,
      errorToThrow: errorToThrow,
    );
  }

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> limit(
    int count, {
    String? referencedTable,
  }) {
    return _Batch4MockFilterBuilder(
      table: table,
      tables: tables,
      operationLog: operationLog,
      mode: mode,
      updateValues: updateValues,
      predicates: predicates,
      orderColumn: orderColumn,
      orderAscending: orderAscending,
      limitCount: count,
      shouldThrow: shouldThrow,
      errorToThrow: errorToThrow,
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

User _makeUser(String id, {String email = 'user@example.com'}) => User(
      id: id,
      email: email,
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-12-01T00:00:00Z',
    );

void main() {
  const userA = '11111111-1111-4111-8111-111111111111';
  const userB = '22222222-2222-4222-8222-222222222222';
  const groupId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GroupService.resetToDefaults();
    await GroupExtrasService.clearAll(groupId);
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = true;
  });

  tearDown(() async {
    await GroupService.resetToDefaults();
    SupabaseService.instance.mockClient = null;
    SupabaseService.instance.mockCurrentUser = null;
    SupabaseService.instance.initializedForTesting = false;
    NetworkService.mockIsOnline = null;
  });

  group('Item 1 — getGroupMessages reads Supabase, resolves names, merges cache, offline fallback',
      () {
    test(
        'merges Supabase rows with local cache (server wins on id, local-only kept, resolves profile name, offline falls back)',
        () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'studynest_group_messages_$groupId',
        jsonEncode([
          GroupMessage(
            id: 'srv-msg-1',
            groupId: groupId,
            senderId: userB,
            senderName: 'Stale Name',
            content: 'Stale local version',
            createdAt: DateTime.utc(2026, 12, 6, 9, 0),
          ).toJson(),
          GroupMessage(
            id: 'msg_local_only_1',
            groupId: groupId,
            senderId: userA,
            senderName: 'Arthur',
            content: 'Local unsynced draft',
            createdAt: DateTime.utc(2026, 12, 6, 9, 5),
            isMe: true,
          ).toJson(),
        ]),
      );

      final tables = <String, List<Map<String, dynamic>>>{
        'profiles': [
          {'id': userB, 'display_name': 'Sadie Adler'},
          {'id': userA, 'display_name': 'Arthur Morgan'},
        ],
        'group_messages': [
          {
            'id': 'srv-msg-1',
            'group_id': groupId,
            'sender_id': userB,
            'content': 'Server updated message',
            'created_at': '2026-12-06T09:00:00.000Z',
          },
          {
            'id': 'srv-msg-2',
            'group_id': groupId,
            'sender_id': userA,
            'content': 'Second server message',
            'created_at': '2026-12-06T09:10:00.000Z',
          },
        ],
      };

      SupabaseService.instance.mockClient =
          _Batch4MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      final onlineMsgs = await GroupService.getGroupMessages(groupId);
      expect(onlineMsgs.length, 3);
      // Oldest-first ordering
      expect(onlineMsgs[0].id, 'srv-msg-1');
      expect(onlineMsgs[0].content, 'Server updated message');
      expect(onlineMsgs[0].senderName, 'Sadie Adler');
      expect(onlineMsgs[1].id, 'msg_local_only_1');
      expect(onlineMsgs[2].id, 'srv-msg-2');
      expect(onlineMsgs[2].senderName, 'Arthur Morgan');
      expect(onlineMsgs[2].isMe, isTrue);

      // Offline falls back cleanly to persisted local cache
      NetworkService.mockIsOnline = false;
      final offlineMsgs = await GroupService.getGroupMessages(groupId);
      expect(offlineMsgs.length, 3);
      expect(offlineMsgs.first.content, 'Server updated message');
    });
  });

  group('Item 2 — Own-message Realtime echo deduplication', () {
    testWidgets(
        'sending a message and receiving the server Realtime echo yields exactly one row with server UUID',
        (tester) async {
      final tables = <String, List<Map<String, dynamic>>>{
        'profiles': [
          {'id': userA, 'display_name': 'Arthur Morgan'},
        ],
        'group_messages': [],
      };
      final mockClient = _Batch4MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupChatScreen(
            groupId: groupId,
            groupName: 'Calc Squad',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Hello Realtime!');
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await tester.pumpAndSettle();

      expect(find.text('Hello Realtime!'), findsOneWidget);

      // Feed back the Supabase Realtime INSERT echo with a real UUID id
      final channel = mockClient.channelsByTopic['group_messages_$groupId']!;
      channel.emitInsert({
        'id': '99999999-9999-4999-8999-999999999999',
        'group_id': groupId,
        'sender_id': userA,
        'content': 'Hello Realtime!',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      await tester.pumpAndSettle();

      // Must still render exactly ONE row, now backed by the server UUID in cache
      expect(find.text('Hello Realtime!'), findsOneWidget);
      NetworkService.mockIsOnline = false;
      final cached = await GroupService.getGroupMessages(groupId);
      expect(cached.length, 1);
      expect(cached.first.id, '99999999-9999-4999-8999-999999999999');
    });
  });

  group('Item 3 — Realtime channel reuse & dispose unsubscribe', () {
    testWidgets(
        'opening/closing GroupChatScreen twice creates 1 active channel at a time and removes it on dispose',
        (tester) async {
      final tables = <String, List<Map<String, dynamic>>>{
        'group_messages': [],
        'profiles': [],
      };
      final mockClient = _Batch4MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupChatScreen(groupId: groupId, groupName: 'Room 1'),
        ),
      );
      await tester.pumpAndSettle();

      // Calling getMessageStream again for the same group while open reuses the channel
      GroupService.getMessageStream(groupId);
      expect(GroupService.activeMessageChannelCount, 1);
      expect(mockClient.createdChannels.length, 1);

      // Balance extra stream reference so widget dispose unsubscribes completely
      await GroupService.releaseMessageStream(groupId);
      expect(GroupService.activeMessageChannelCount, 1);

      // Unmount chat #1 -> removes channel
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();
      expect(GroupService.activeMessageChannelCount, 0);
      expect(mockClient.removedChannels, ['group_messages_$groupId']);

      // Re-open chat #2 -> subscribes once again, leaving 1 channel active
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupChatScreen(groupId: groupId, groupName: 'Room 1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(GroupService.activeMessageChannelCount, 1);
      expect(mockClient.createdChannels.length, 2);

      // Close chat #2 -> removes again
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();
      expect(GroupService.activeMessageChannelCount, 0);
      expect(mockClient.removedChannels.length, 2);
    });

    testWidgets('GroupInvitesScreen removes invite channel on dispose',
        (tester) async {
      final mockClient = _Batch4MockSupabaseClient(tables: {'group_invites': []});
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupInvitesScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(GroupService.activeInviteChannelCount, 1);

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pumpAndSettle();
      expect(GroupService.activeInviteChannelCount, 0);
      expect(mockClient.removedChannels, ['public:group_invites:$userA']);
    });
  });

  group('Item 4 — Last-member DELETE policies migration verification', () {
    test(
        'migration defines groups DELETE + group_challenges DELETE fix with no recursive group_members policy',
        () {
      const migrationPath =
          'supabase/migrations/20261206010000_v2_groups_delete_policies.sql';
      final file = File(migrationPath);
      expect(file.existsSync(), isTrue);

      final sql = file.readAsStringSync();
      expect(sql.contains('public.is_last_group_member(p_group_id uuid)'), isTrue);
      expect(sql.contains('public.is_last_group_member(p_group_id text)'), isTrue);
      expect(sql.contains('security definer'), isTrue);
      expect(sql.contains('on public.groups'), isTrue);
      expect(sql.contains('for delete'), isTrue);
      expect(sql.contains('on public.group_challenges'), isTrue);
      expect(sql.contains('on public.group_members'), isFalse);
    });

    test('last-member leaveGroup deletes groups BEFORE group_members', () async {
      final tables = <String, List<Map<String, dynamic>>>{
        'groups': [
          {'id': groupId, 'name': 'Solo', 'subject': 'Calc', 'created_by': userB},
        ],
        'group_members': [
          {'id': 'gm1', 'group_id': groupId, 'user_id': userA, 'role': 'member'},
        ],
        'group_challenges': [
          {'id': 'ch1', 'group_id': groupId, 'creator_id': userB},
        ],
      };
      final mockClient = _Batch4MockSupabaseClient(tables: tables);
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await GroupService.leaveGroup(groupId);

      final delChallenges = mockClient.operationLog.indexOf('delete:group_challenges');
      final delGroups = mockClient.operationLog.indexOf('delete:groups');
      final delMembers = mockClient.operationLog.indexOf('delete:group_members');
      expect(delChallenges, greaterThanOrEqualTo(0));
      expect(delGroups, greaterThan(delChallenges));
      expect(delMembers, greaterThan(delGroups));
    });
  });

  group('Item 5 — Supabase-first writes fail loudly without fake local state', () {
    test('failed sendMessage, inviteUser, and createChallenge throw and keep cache clean',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final mockClient = _Batch4MockSupabaseClient(
        tables: {'profiles': [], 'group_members': [], 'group_invites': []},
        failingInsertTables: {
          'group_messages',
          'group_invites',
          'group_challenges',
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await expectLater(
        () => GroupService.sendMessage(groupId: groupId, content: 'Will fail'),
        throwsA(anything),
      );
      expect(prefs.containsKey('studynest_group_messages_$groupId'), isFalse);

      await expectLater(
        () => GroupService.inviteUser(
          groupId: groupId,
          groupName: 'Calc Squad',
          inviteeId: userB,
          inviteeName: 'Sadie',
        ),
        throwsA(anything),
      );
      expect(prefs.containsKey('studynest_group_invites'), isFalse);

      await expectLater(
        () => GroupExtrasService.createChallenge(
          groupId: groupId,
          subject: 'Calculus',
          questionCount: 5,
        ),
        throwsA(anything),
      );
      expect(await GroupExtrasService.getChallenges(groupId), isEmpty);
    });
  });

  group('Item 6 — joinGroup duplicate guard shows Already a member', () {
    test('re-joining returns false without throwing (both existing-row and 23505)',
        () async {
      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'groups': [
            {
              'id': groupId,
              'name': 'Calc Squad',
              'subject': 'Calculus',
              'is_public': true,
            },
          ],
          'group_members': [
            {'id': 'gm1', 'group_id': groupId, 'user_id': userA, 'role': 'member'},
          ],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      expect(await GroupService.joinGroup(groupId), isFalse);

      // Even if pre-check is empty, unique constraint 23505 is caught cleanly
      mockClient.tables['group_members']!.clear();
      mockClient.simulateDuplicateOnGroupMembersInsert = true;
      expect(await GroupService.joinGroup(groupId), isFalse);
    });

    testWidgets('GroupDetailScreen shows Already a member when re-joining',
        (tester) async {
      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'groups': [
            {
              'id': groupId,
              'name': 'Calc Squad',
              'subject': 'Calculus',
              'is_public': true,
            },
          ],
          'group_members': [],
          'profiles': [
            {'id': userA, 'display_name': 'Arthur'},
          ],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      const unjoinedSnapshot = StudyGroup(
        id: groupId,
        name: 'Calc Squad',
        subject: 'Calculus',
        memberCount: 1,
        isJoined: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupDetailScreen(group: unjoinedSnapshot),
        ),
      );
      await tester.pumpAndSettle();

      // Simulate user already having joined from another tab/device before tapping Join Group
      mockClient.tables['group_members']!.add({
        'id': 'gm1',
        'group_id': groupId,
        'user_id': userA,
        'role': 'member',
      });

      await tester.tap(find.text('Join Group'));
      await tester.pumpAndSettle();

      expect(find.text('Already a member'), findsOneWidget);
    });
  });

  group('Item 7 — Accept-before-join ordering', () {
    test('failing joinGroup on accept leaves invite pending remotely and locally',
        () async {
      const inviteId = 'inv-uuid-1';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'studynest_group_invites',
        jsonEncode([
          GroupInvite(
            id: inviteId,
            groupId: groupId,
            groupName: 'Calc Squad',
            inviterId: userB,
            inviterName: 'Sadie',
            inviteeId: userA,
            status: 'pending',
            createdAt: DateTime.utc(2026, 12, 6, 9, 0),
          ).toJson(),
        ]),
      );

      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'group_invites': [
            {
              'id': inviteId,
              'group_id': groupId,
              'inviter_id': userB,
              'invitee_id': userA,
              'status': 'pending',
            },
          ],
          'group_members': [],
        },
        failingInsertTables: {'group_members'},
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await expectLater(
        () => GroupService.respondToInvite(inviteId: inviteId, accept: true),
        throwsA(anything),
      );

      expect(mockClient.tables['group_invites']!.first['status'], 'pending');
      final remainingPending = await GroupService.getPendingInvites();
      expect(remainingPending.length, 1);
      expect(remainingPending.first.id, inviteId);
    });
  });

  group('Item 8, 9, 10, 11, 13 — Find Users, Layout, Shared Materials, Owl, Online count',
      () {
    testWidgets(
        'signed-in Find Users with no results shows empty state (no Maya/Jonas/Sofia) and requires explicit group pick',
        (tester) async {
      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'profiles': [],
          'groups': [
            {'id': groupId, 'name': 'Calc Squad', 'subject': 'Calculus', 'is_public': true},
          ],
          'group_members': [
            {'id': 'gm1', 'group_id': groupId, 'user_id': userA, 'role': 'admin'},
          ],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FindUsersScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No users found'), findsOneWidget);
      expect(find.text('Maya Santos'), findsNothing);
      expect(find.text('Jonas Reyes'), findsNothing);
      expect(find.text('Sofia Cruz'), findsNothing);
      expect(find.text('Calculus Crew'), findsNothing);

      // GroupChatScreen with empty groupId shows honest missing-group message, not Calculus Crew
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupChatScreen(groupId: '', groupName: ''),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No study group selected. Open a group first to view its chat.'),
        findsOneWidget,
      );
      expect(find.text('Calculus Crew'), findsNothing);
    });

    testWidgets(
        'Find Users Invite button lays out at 1280x800 with zero exceptions and finite size',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'profiles': [
            {
              'id': userB,
              'display_name': 'Sadie Adler',
              'subjects': ['Calculus'],
              'level': 4,
              'hidden_from_search': false,
            },
          ],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FindUsersScreen(
            groupId: groupId,
            groupName: 'Calc Squad',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final inviteBtn = find.widgetWithText(ElevatedButton, 'Invite');
      expect(inviteBtn, findsOneWidget);
      final size = tester.getSize(inviteBtn);
      expect(size.width, greaterThan(0));
      expect(size.width.isFinite, isTrue);
      expect(size.height, greaterThan(0));
      expect(size.height.isFinite, isTrue);
    });

    testWidgets(
        'GroupDetailScreen & StudyGroupsScreen omit Shared Materials and online counts',
        (tester) async {
      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'groups': [
            {
              'id': groupId,
              'name': 'Calc Squad',
              'subject': 'Calculus',
              'created_by': userA,
              'is_public': true,
            },
          ],
          'group_members': [
            {'id': 'gm1', 'group_id': groupId, 'user_id': userA, 'role': 'admin'},
          ],
          'profiles': [
            {'id': userA, 'display_name': 'Arthur'},
          ],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('online'), findsNothing);
      expect(find.text('1 member'), findsOneWidget);

      await tester.tap(find.text('Calc Squad'));
      await tester.pumpAndSettle();

      expect(find.text('Shared Materials'), findsNothing);
      expect(find.textContaining('online'), findsNothing);
      expect(find.text('1 member'), findsOneWidget);
    });
  });

  group('Item 12 — recordChallengeAttempt missing local challenge handling', () {
    test('fetches challenge from Supabase when absent locally and records completely',
        () async {
      const challengeId = 'challenge-remote-1';
      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'group_challenges': [
            {
              'id': challengeId,
              'group_id': groupId,
              'creator_id': userB,
              'creator_name': 'Sadie',
              'subject': 'Calculus',
              'question_count': 5,
              'created_at': '2026-12-06T08:00:00Z',
            },
          ],
          'challenge_attempts': [],
          'quiz_scores': [],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      final attempt = await GroupExtrasService.recordChallengeAttempt(
        groupId: groupId,
        challengeId: challengeId,
        score: 4,
        total: 5,
      );

      expect(attempt.percentage, 80);
      expect(mockClient.tables['challenge_attempts']!.length, 1);
      final cachedChallenges = await GroupExtrasService.getChallenges(groupId);
      expect(cachedChallenges.length, 1);
      expect(cachedChallenges.first.attempts.length, 1);
      expect(cachedChallenges.first.attempts.first.percentage, 80);
    });

    test('throws and performs zero writes when challenge does not exist anywhere',
        () async {
      final mockClient = _Batch4MockSupabaseClient(
        tables: {
          'group_challenges': [],
          'challenge_attempts': [],
        },
      );
      SupabaseService.instance.mockClient = mockClient;
      SupabaseService.instance.mockCurrentUser = _makeUser(userA);
      SupabaseService.instance.initializedForTesting = true;

      await expectLater(
        () => GroupExtrasService.recordChallengeAttempt(
          groupId: groupId,
          challengeId: 'nonexistent-challenge',
          score: 3,
          total: 5,
        ),
        throwsA(isA<GroupActionException>()),
      );

      expect(mockClient.tables['challenge_attempts'], isEmpty);
    });
  });
}
