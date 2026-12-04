import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_nest/models/group_invite.dart';
import 'package:study_nest/screens/groups/find_users_screen.dart';
import 'package:study_nest/screens/groups/group_invites_screen.dart';
import 'package:study_nest/screens/groups/study_groups_screen.dart';
import 'package:study_nest/services/group_service.dart';
import 'package:study_nest/services/network_service.dart';
import 'package:study_nest/theme/app_theme.dart';

void main() {
  final uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GroupService.resetToDefaults();
    NetworkService.mockIsOnline = true;
  });

  tearDown(() {
    NetworkService.mockIsOnline = null;
  });

  group('Real Group Invites (No Seed Invites)', () {
    test('fresh install returns zero invites and stores nothing in SharedPreferences', () async {
      final invites = await GroupService.getPendingInvites();
      expect(invites, isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('studynest_group_invites'), isFalse);
    });

    test('one-time cleanup drops exactly inv_default_1 and inv_default_2 and keeps real UUID invites', () async {
      final prefs = await SharedPreferences.getInstance();
      const realId = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
      final stored = [
        GroupInvite(
          id: 'inv_default_1',
          groupId: 'group_calc_crew',
          groupName: 'Calculus Crew',
          inviterId: 'user_maya',
          inviterName: 'Maya Santos',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.utc(2026, 12, 1, 10, 0),
        ).toJson(),
        GroupInvite(
          id: 'inv_default_2',
          groupId: 'group_bio_squad',
          groupName: 'Bio Study Squad',
          inviterId: 'user_jonas',
          inviterName: 'Jonas Reyes',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.utc(2026, 12, 1, 11, 0),
        ).toJson(),
        GroupInvite(
          id: realId,
          groupId: 'group_history_buffs',
          groupName: 'History Buffs',
          inviterId: 'real-user-1',
          inviterName: 'Alvin',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.utc(2026, 12, 4, 12, 0),
        ).toJson(),
      ];

      await prefs.setString('studynest_group_invites', jsonEncode(stored));

      final pending = await GroupService.getPendingInvites();
      expect(pending.length, 1);
      expect(pending.first.id, realId);
      expect(pending.first.groupName, 'History Buffs');

      // Verify cleanup persisted back to SharedPreferences
      final persistedRaw = prefs.getString('studynest_group_invites')!;
      final persistedList = jsonDecode(persistedRaw) as List<dynamic>;
      expect(persistedList.length, 1);
      expect((persistedList.first as Map)['id'], realId);
    });

    test('one-time cleanup removes storage key when only legacy seed invites existed', () async {
      final prefs = await SharedPreferences.getInstance();
      final stored = [
        GroupInvite(
          id: 'inv_default_1',
          groupId: 'group_calc_crew',
          groupName: 'Calculus Crew',
          inviterId: 'user_maya',
          inviterName: 'Maya Santos',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.utc(2026, 12, 1, 10, 0),
        ).toJson(),
        GroupInvite(
          id: 'inv_default_2',
          groupId: 'group_bio_squad',
          groupName: 'Bio Study Squad',
          inviterId: 'user_jonas',
          inviterName: 'Jonas Reyes',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.utc(2026, 12, 1, 11, 0),
        ).toJson(),
      ];

      await prefs.setString('studynest_group_invites', jsonEncode(stored));

      final pending = await GroupService.getPendingInvites();
      expect(pending, isEmpty);
      expect(prefs.containsKey('studynest_group_invites'), isFalse);
    });

    test('real invite created via inviteUser appears in getPendingInvites with UUID v4', () async {
      await GroupService.inviteUser(
        groupId: 'group_history_buffs',
        groupName: 'History Buffs',
        inviteeId: 'user-target-123',
        inviteeName: 'Maya Santos',
      );

      final pending = await GroupService.getPendingInvites();
      expect(pending.length, 1);
      expect(uuidRegex.hasMatch(pending.first.id), isTrue);
      expect(pending.first.groupId, 'group_history_buffs');
      expect(pending.first.groupName, 'History Buffs');
      expect(pending.first.status, 'pending');
    });

    testWidgets('fresh StudyGroupsScreen shows View Invites (0) and inbox displays No pending invitations', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyGroupsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final invitesBtn = find.text('View Invites (0)');
      expect(invitesBtn, findsOneWidget);

      await tester.ensureVisible(invitesBtn);
      await tester.tap(invitesBtn);
      await tester.pumpAndSettle();

      expect(find.byType(GroupInvitesScreen), findsOneWidget);
      expect(find.text('No pending invitations'), findsOneWidget);
    });

    testWidgets('real FindUsersScreen invite appears in GroupInvitesScreen, Accept joins group and Decline empties inbox', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FindUsersScreen(
            groupId: 'group_history_buffs',
            groupName: 'History Buffs',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Invite first user to History Buffs
      await tester.tap(find.widgetWithText(ElevatedButton, 'Invite').first);
      await tester.pumpAndSettle();

      // Add a second real invite for Physics Pioneers
      await GroupService.inviteUser(
        groupId: 'group_physics_pioneers',
        groupName: 'Physics Pioneers',
        inviteeId: 'user_jonas',
        inviteeName: 'Jonas Reyes',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const GroupInvitesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('History Buffs'), findsOneWidget);
      expect(find.text('Physics Pioneers'), findsOneWidget);

      // Accept History Buffs -> joins group
      await tester.tap(find.widgetWithText(ElevatedButton, 'Accept').first);
      await tester.pumpAndSettle();
      final myGroups = await GroupService.getMyGroups();
      expect(myGroups.any((g) => g.name == 'History Buffs'), isTrue);

      // Decline Physics Pioneers -> removes invite and shows empty state
      await tester.tap(find.widgetWithText(OutlinedButton, 'Decline').first);
      await tester.pumpAndSettle();
      expect(find.text('No pending invitations'), findsOneWidget);
    });
  });
}
