import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/study_group.dart';
import '../models/group_member.dart';
import '../models/group_invite.dart';
import '../models/group_message.dart';
import '../models/user_profile_summary.dart';
import '../ml/question_attempt.dart';
import 'network_service.dart';
import 'supabase_service.dart';

class GroupActionException implements Exception {
  final String message;

  const GroupActionException(this.message);

  @override
  String toString() => message;
}

class GroupLeavePreview {
  final bool isLastMember;
  final bool isOnlyAdmin;
  final String? nextAdminUserId;
  final String? nextAdminName;

  const GroupLeavePreview({
    required this.isLastMember,
    required this.isOnlyAdmin,
    this.nextAdminUserId,
    this.nextAdminName,
  });
}

class _SignedInLeaveState {
  final List<Map<String, dynamic>> remainingRows;
  final bool leaverIsAdmin;
  final Map<String, dynamic>? nextAdminRow;

  const _SignedInLeaveState({
    required this.remainingRows,
    required this.leaverIsAdmin,
    required this.nextAdminRow,
  });
}

class GroupService {
  static const String _joinedGroupsKey = 'studynest_joined_groups';
  static const String _allGroupsKey = 'studynest_all_groups';
  static const String _invitesKey = 'studynest_group_invites';
  static const String _messagesPrefix = 'studynest_group_messages_';

  // Seed default groups
  static final List<StudyGroup> defaultGroups = [
    const StudyGroup(
      id: 'group_calc_crew',
      name: 'Calculus Crew',
      subject: 'Calculus',
      description: 'Daily calculus problem solving, exam prep, and peer review.',
      memberCount: 12,
      isPublic: true,
      isJoined: true,
    ),
    const StudyGroup(
      id: 'group_bio_squad',
      name: 'Bio Study Squad',
      subject: 'Biology',
      description: 'Flashcard review, cell structure discussions, and biology notes.',
      memberCount: 8,
      isPublic: true,
      isJoined: true,
    ),
    const StudyGroup(
      id: 'group_history_buffs',
      name: 'History Buffs',
      subject: 'History',
      description: 'WW2 timeline analysis and modern world history discussions.',
      memberCount: 15,
      isPublic: true,
      isJoined: false,
    ),
    const StudyGroup(
      id: 'group_physics_pioneers',
      name: 'Physics Pioneers',
      subject: 'Physics',
      description: 'Newtonian mechanics, kinematics, and electromagnetism problem sets.',
      memberCount: 9,
      isPublic: true,
      isJoined: false,
    ),
  ];

  // Seed default students for search (Figma frame 22: Maya Santos, Jonas Reyes, Sofia Cruz)
  static final List<UserProfileSummary> defaultRegisteredUsers = [
    const UserProfileSummary(
      id: 'user_maya',
      name: 'Maya Santos',
      subject: 'Calculus',
      level: 'Level 5',
    ),
    const UserProfileSummary(
      id: 'user_jonas',
      name: 'Jonas Reyes',
      subject: 'Biology',
      level: 'Level 4',
    ),
    const UserProfileSummary(
      id: 'user_sofia',
      name: 'Sofia Cruz',
      subject: 'History',
      level: 'Level 6',
    ),
  ];

  // In-memory mock/active streams and Realtime channel registries for live updates
  static final Map<String, StreamController<GroupMessage>> _messageStreams = {};
  static final Map<String, RealtimeChannel> _activeMessageChannels = {};
  static final Map<String, int> _messageChannelRefCounts = {};

  static final StreamController<GroupInvite> _inviteStreamController =
      StreamController<GroupInvite>.broadcast();
  static final Map<String, RealtimeChannel> _activeInviteChannels = {};
  static final Map<String, int> _inviteChannelRefCounts = {};

  static final Map<String, String> _cachedProfileNames = {};
  static int _localMsgSeq = 0;

  @visibleForTesting
  static int get activeMessageChannelCount => _activeMessageChannels.length;

  @visibleForTesting
  static int get activeInviteChannelCount => _activeInviteChannels.length;

  @visibleForTesting
  static bool hasActiveMessageChannel(String groupId) =>
      _activeMessageChannels.containsKey(groupId);

  @visibleForTesting
  static bool hasActiveInviteChannel(String key) =>
      _activeInviteChannels.containsKey(key);

  // Test reset helper
  static Future<void> resetToDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_joinedGroupsKey);
    await prefs.remove(_allGroupsKey);
    await prefs.remove(_invitesKey);
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_messagesPrefix)) {
        await prefs.remove(key);
      }
    }
    _activeMessageChannels.clear();
    _messageChannelRefCounts.clear();
    _activeInviteChannels.clear();
    _inviteChannelRefCounts.clear();
    _cachedProfileNames.clear();
    for (final controller in _messageStreams.values) {
      await controller.close();
    }
    _messageStreams.clear();
  }

  /// Get groups joined by the user (My Groups)
  static Future<List<StudyGroup>> getMyGroups() async {
    final all = await _loadAllGroups();
    return all.where((g) => g.isJoined).toList();
  }

  /// Get public groups available to join (Discover)
  static Future<List<StudyGroup>> getDiscoverGroups() async {
    final all = await _loadAllGroups();
    return all.where((g) => !g.isJoined && g.isPublic).toList();
  }

  /// Join a group. Returns `true` if newly joined, `false` if already a member.
  static Future<bool> joinGroup(String groupId) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    Future<void> markJoinedInCache({required bool seedDefaults, required bool incrementCount}) async {
      final all = await _loadFromCache(seedDefaults: seedDefaults);
      final index = all.indexWhere((g) => g.id == groupId);
      if (index >= 0) {
        final alreadyJoined = all[index].isJoined;
        all[index] = all[index].copyWith(
          isJoined: true,
          memberCount: (incrementCount && !alreadyJoined)
              ? all[index].memberCount + 1
              : all[index].memberCount,
        );
        await _saveAllGroups(all);
      }
    }

    if (isSignedIn) {
      final existingRows = await SupabaseService.instance.client
          .from('group_members')
          .select('user_id')
          .eq('group_id', groupId)
          .eq('user_id', user.id);
      if ((existingRows as List).isNotEmpty) {
        await markJoinedInCache(seedDefaults: false, incrementCount: false);
        return false;
      }

      try {
        await SupabaseService.instance.client.from('group_members').insert({
          'group_id': groupId,
          'user_id': user.id,
          'role': 'member',
        });
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final isUniqueViolation = (e is PostgrestException && e.code == '23505') ||
            msg.contains('23505') ||
            msg.contains('duplicate key') ||
            msg.contains('unique');
        if (isUniqueViolation) {
          await markJoinedInCache(seedDefaults: false, incrementCount: false);
          return false;
        }
        rethrow;
      }

      await markJoinedInCache(seedDefaults: false, incrementCount: true);
      return true;
    } else {
      // Guest: local-only cache
      final all = await _loadFromCache(seedDefaults: true);
      final index = all.indexWhere((g) => g.id == groupId);
      if (index >= 0) {
        if (all[index].isJoined) {
          return false;
        }
        all[index] = all[index].copyWith(
          isJoined: true,
          memberCount: all[index].memberCount + 1,
        );
        await _saveAllGroups(all);
        return true;
      }
      return false;
    }
  }

  /// Compute the consequence shown in the Leave Group confirmation dialog.
  static Future<GroupLeavePreview> getLeaveGroupPreview(String groupId) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (!isSignedIn) {
      return const GroupLeavePreview(
        isLastMember: true,
        isOnlyAdmin: true,
      );
    }

    final state = await _computeSignedInLeaveState(groupId, user);
    if (state.remainingRows.isEmpty) {
      return GroupLeavePreview(
        isLastMember: true,
        isOnlyAdmin: state.leaverIsAdmin,
      );
    }

    if (state.nextAdminRow != null) {
      final nextAdminUserId = state.nextAdminRow!['user_id']?.toString() ?? '';
      String nextAdminName = nextAdminUserId.length >= 8
          ? nextAdminUserId.substring(0, 8)
          : nextAdminUserId;
      if (nextAdminUserId.isNotEmpty) {
        try {
          final profRes = await SupabaseService.instance.client
              .from('profiles')
              .select('id, display_name')
              .eq('id', nextAdminUserId);
          final rows = profRes as List;
          if (rows.isNotEmpty) {
            final dbName =
                (rows.first as Map)['display_name']?.toString().trim();
            if (dbName != null && dbName.isNotEmpty) {
              nextAdminName = dbName;
            }
          }
        } catch (e) {
          debugPrint('Supabase next-admin profile lookup note: $e');
        }
      }
      return GroupLeavePreview(
        isLastMember: false,
        isOnlyAdmin: true,
        nextAdminUserId: nextAdminUserId,
        nextAdminName: nextAdminName,
      );
    }

    return const GroupLeavePreview(
      isLastMember: false,
      isOnlyAdmin: false,
    );
  }

  /// Leave a study group with Messenger-style admin succession or last-member deletion.
  static Future<void> leaveGroup(String groupId) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;
    final prefs = await SharedPreferences.getInstance();

    if (isSignedIn) {
      final client = SupabaseService.instance.client;
      final state = await _computeSignedInLeaveState(groupId, user);
      var deletedGroup = false;

      if (state.remainingRows.isEmpty) {
        // Delete non-FK challenges first, then delete the group while the user is still
        // the last remaining member (satisfies is_last_group_member RLS and cascades children).
        await client.from('group_challenges').delete().eq('group_id', groupId);
        await client.from('groups').delete().eq('id', groupId);
        await client
            .from('group_members')
            .delete()
            .eq('group_id', groupId)
            .eq('user_id', user.id);
        deletedGroup = true;
      } else {
        if (state.nextAdminRow != null) {
          final nextAdminUserId =
              state.nextAdminRow!['user_id']?.toString() ?? '';
          if (nextAdminUserId.isNotEmpty) {
            await client
                .from('group_members')
                .update({'role': 'admin'})
                .eq('group_id', groupId)
                .eq('user_id', nextAdminUserId);
          }
        }
        await client
            .from('group_members')
            .delete()
            .eq('group_id', groupId)
            .eq('user_id', user.id);
      }

      final all = await _loadFromCache(seedDefaults: false);
      if (deletedGroup) {
        all.removeWhere((g) => g.id == groupId);
        await _saveAllGroups(all);
        await prefs.remove('$_messagesPrefix$groupId');
        await prefs.remove('group_challenges_$groupId');
      } else {
        final index = all.indexWhere((g) => g.id == groupId);
        if (index >= 0) {
          final existing = all[index];
          all[index] = existing.copyWith(
            isJoined: false,
            memberCount: (existing.memberCount - 1).clamp(0, 999999),
          );
          await _saveAllGroups(all);
        }
      }
    } else {
      // Guest: local-only groups only have the guest as member, so leaving removes the local group.
      final all = await _loadFromCache(seedDefaults: true);
      all.removeWhere((g) => g.id == groupId);
      await _saveAllGroups(all);
      await prefs.remove('$_messagesPrefix$groupId');
      await prefs.remove('group_challenges_$groupId');
    }
  }

  static Future<_SignedInLeaveState> _computeSignedInLeaveState(
    String groupId,
    User user,
  ) async {
    final client = SupabaseService.instance.client;
    final membersResponse = await client
        .from('group_members')
        .select('id, group_id, user_id, role, joined_at')
        .eq('group_id', groupId)
        .order('joined_at', ascending: true);

    final memberRows = (membersResponse as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    String? createdBy;
    try {
      final groupResponse = await client
          .from('groups')
          .select('id, created_by')
          .eq('id', groupId);
      final groupRows = groupResponse as List;
      if (groupRows.isNotEmpty) {
        createdBy = (groupRows.first as Map)['created_by']?.toString();
      }
    } catch (e) {
      debugPrint('Supabase group creator lookup note: $e');
    }
    if (createdBy == null || createdBy.isEmpty) {
      final cached = await _loadFromCache(seedDefaults: false);
      for (final g in cached) {
        if (g.id == groupId && g.createdBy != null && g.createdBy!.isNotEmpty) {
          createdBy = g.createdBy;
          break;
        }
      }
    }

    Map<String, dynamic>? leaverRow;
    final remainingRows = <Map<String, dynamic>>[];
    for (final row in memberRows) {
      final uid = row['user_id']?.toString();
      if (uid == user.id && leaverRow == null) {
        leaverRow = row;
      } else if (uid != user.id) {
        remainingRows.add(row);
      }
    }

    bool isAdminRow(Map<String, dynamic> row) {
      final role = row['role']?.toString().toLowerCase() ?? 'member';
      final uid = row['user_id']?.toString();
      return role == 'admin' ||
          (createdBy != null && createdBy.isNotEmpty && uid == createdBy);
    }

    final leaverIsAdmin =
        (leaverRow != null && isAdminRow(leaverRow)) ||
        (createdBy != null && createdBy.isNotEmpty && createdBy == user.id);
    final hasOtherAdmin = remainingRows.any(isAdminRow);
    final nextAdminRow =
        (leaverIsAdmin && !hasOtherAdmin && remainingRows.isNotEmpty)
            ? remainingRows.first
            : null;

    return _SignedInLeaveState(
      remainingRows: remainingRows,
      leaverIsAdmin: leaverIsAdmin,
      nextAdminRow: nextAdminRow,
    );
  }

  /// Create a new study group
  static Future<StudyGroup> createGroup({
    required String name,
    required String subject,
    required String description,
  }) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (isSignedIn) {
      final groupId = QuestionAttempt.generateUuidV4();
      final newGroup = StudyGroup(
        id: groupId,
        name: name,
        subject: subject,
        description: description,
        createdBy: user.id,
        memberCount: 1,
        isPublic: true,
        isJoined: true, // Creator is immediately joined
      );

      // Persist to Supabase first; rethrows on failure
      await SupabaseService.instance.client.from('groups').insert({
        'id': groupId,
        'name': name,
        'subject': subject,
        'description': description,
        'created_by': user.id,
        'is_public': true,
      });

      await SupabaseService.instance.client.from('group_members').insert({
        'group_id': groupId,
        'user_id': user.id,
        'role': 'admin',
      });

      // Update local cache only after Supabase succeeds
      final all = await _loadFromCache(seedDefaults: false);
      all.insert(0, newGroup);
      await _saveAllGroups(all);

      return newGroup;
    } else {
      // Guest: local-only group creation
      final groupId = 'group_${DateTime.now().millisecondsSinceEpoch}';
      final newGroup = StudyGroup(
        id: groupId,
        name: name,
        subject: subject,
        description: description,
        createdBy: null,
        memberCount: 1,
        isPublic: true,
        isJoined: true, // Creator is immediately joined
      );

      final all = await _loadFromCache(seedDefaults: true);
      all.insert(0, newGroup);
      await _saveAllGroups(all);

      return newGroup;
    }
  }

  /// Get Group details (members, shared materials, recent messages)
  static Future<Map<String, dynamic>> getGroupDetail(String groupId) async {
    final all = await _loadAllGroups();
    final group = all.firstWhere(
      (g) => g.id == groupId,
      orElse: () => StudyGroup(id: groupId, name: 'Study Group', subject: 'General'),
    );

    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    final members = isSignedIn
        ? await _loadSignedInGroupMembers(group, user)
        : await _loadGuestGroupMembers(group);

    final messages = await getGroupMessages(groupId);

    return {
      'group': group,
      'members': members,
      'messages': messages,
    };
  }

  /// Search registered users by partial name (e.g. "May" -> "Maya Santos").
  /// Signed-in users query Supabase only and never fall back to seed users.
  /// Guests keep the demo seed list when searching offline.
  static Future<List<UserProfileSummary>> searchUsers(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (isSignedIn) {
      try {
        // Honest limitation: The public.profiles SELECT RLS policy is broad
        // (using (true) - any authenticated user can read profile rows), so
        // hidden_from_search hides the user from Find Users SEARCH RESULTS only;
        // it does not make the row unreadable by direct ID lookup.
        final res = await SupabaseService.instance.client
            .from('profiles')
            .select('id, display_name, subjects, level')
            .eq('hidden_from_search', false)
            .ilike('display_name', '%$q%')
            .limit(20);

        return (res as List)
            .map((row) => UserProfileSummary.fromJson(
                Map<String, dynamic>.from(row as Map)))
            .toList();
      } catch (e) {
        debugPrint('Supabase searchUsers note: $e');
        return [];
      }
    }

    // Try Supabase for unauthenticated initialized clients if available
    if (SupabaseService.instance.isInitialized) {
      try {
        final res = await SupabaseService.instance.client
            .from('profiles')
            .select('id, display_name, subjects, level')
            .eq('hidden_from_search', false)
            .ilike('display_name', '%$q%')
            .limit(20);

        if ((res as List).isNotEmpty) {
          return res
              .map((row) => UserProfileSummary.fromJson(
                  Map<String, dynamic>.from(row as Map)))
              .toList();
        }
      } catch (e) {
        debugPrint('Supabase searchUsers note: $e');
      }
    }

    // Guest demo fallback
    return defaultRegisteredUsers
        .where((u) => u.name.toLowerCase().contains(q))
        .toList();
  }

  /// Format an inviter's or sender's display name, stripping domain if it looks like an email.
  static String formatInviterDisplayName(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return 'Group Admin';
    final atIndex = trimmed.indexOf('@');
    if (atIndex >= 0) {
      final prefix = trimmed.substring(0, atIndex).trim();
      return prefix.isNotEmpty ? prefix : 'Group Admin';
    }
    return trimmed;
  }

  static Future<String> _resolveCurrentUserDisplayName({
    String fallback = 'You',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (isSignedIn) {
      final cached = _cachedProfileNames[user.id];
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
      try {
        final profileRes = await SupabaseService.instance.client
            .from('profiles')
            .select('display_name')
            .eq('id', user.id);
        final rows = profileRes as List;
        if (rows.isNotEmpty) {
          final dbName =
              (rows.first as Map)['display_name']?.toString().trim();
          if (dbName != null && dbName.isNotEmpty) {
            final formatted = formatInviterDisplayName(dbName);
            _cachedProfileNames[user.id] = formatted;
            return formatted;
          }
        }
      } catch (e) {
        debugPrint('Supabase user profile lookup note: $e');
      }

      final localName = prefs.getString('user_display_name')?.trim();
      if (localName != null && localName.isNotEmpty) {
        return formatInviterDisplayName(localName);
      }

      final metaName = (user.userMetadata?['display_name'] as String?)?.trim();
      if (metaName != null && metaName.isNotEmpty) {
        return formatInviterDisplayName(metaName);
      }

      final email = user.email?.trim();
      if (email != null && email.isNotEmpty) {
        return formatInviterDisplayName(email);
      }
      return fallback;
    }

    final localName = prefs.getString('user_display_name')?.trim();
    if (localName != null && localName.isNotEmpty) {
      return formatInviterDisplayName(localName);
    }
    return fallback;
  }

  static Future<Map<String, String>> _resolveProfileDisplayNames(
    Set<String> userIds,
  ) async {
    final result = <String, String>{};
    if (userIds.isEmpty || !SupabaseService.instance.isInitialized) {
      return result;
    }
    try {
      final res = await SupabaseService.instance.client
          .from('profiles')
          .select('id, display_name')
          .inFilter('id', userIds.toList());
      for (final raw in (res as List)) {
        final p = Map<String, dynamic>.from(raw as Map);
        final pid = p['id']?.toString();
        final pName = p['display_name']?.toString().trim();
        if (pid != null &&
            pid.isNotEmpty &&
            pName != null &&
            pName.isNotEmpty) {
          final formatted = formatInviterDisplayName(pName);
          result[pid] = formatted;
          _cachedProfileNames[pid] = formatted;
        }
      }
    } catch (e) {
      debugPrint('Supabase profile display names lookup note: $e');
    }
    return result;
  }

  /// Returns pending invitee user IDs for [groupId] using Supabase as source
  /// of truth when signed in and falling back to local cache offline / guest.
  static Future<Set<String>> getPendingInvitedUserIdsForGroup(
    String groupId,
  ) async {
    final gId = groupId.trim();
    if (gId.isEmpty) return <String>{};

    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (isSignedIn) {
      try {
        final rows = await SupabaseService.instance.client
            .from('group_invites')
            .select('invitee_id')
            .eq('group_id', gId)
            .eq('status', 'pending');
        return (rows as List)
            .map((r) => (r as Map)['invitee_id']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();
      } catch (e) {
        debugPrint('Supabase getPendingInvitedUserIdsForGroup note: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    if (data == null || data.isEmpty) return <String>{};
    try {
      final list = jsonDecode(data) as List;
      return list
          .map((e) => Map<String, dynamic>.from(e as Map))
          .where((e) =>
              e['group_id'] == gId &&
              (e['status'] ?? 'pending') == 'pending')
          .map((e) => e['invitee_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Send an invite to a user for a group
  static Future<void> inviteUser({
    required String groupId,
    required String groupName,
    required String inviteeId,
    required String inviteeName,
  }) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;
    final inviterId = isSignedIn ? user.id : 'current_user';

    // Guard 1: cannot invite yourself
    if (inviteeId == inviterId) {
      throw const GroupActionException('You cannot invite yourself.');
    }

    // Guard 2: invitee already a member of the group
    if (isSignedIn) {
      var alreadyMember = false;
      try {
        final existingMemberRows = await SupabaseService.instance.client
            .from('group_members')
            .select('user_id')
            .eq('group_id', groupId)
            .eq('user_id', inviteeId);
        if ((existingMemberRows as List).isNotEmpty) {
          alreadyMember = true;
        }
      } catch (e) {
        debugPrint('Supabase invitee membership check note: $e');
      }
      if (alreadyMember) {
        throw GroupActionException('$inviteeName is already in this group.');
      }
    }

    // Guard 3: duplicate pending invite for same person and group
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    List<Map<String, dynamic>> list = [];
    if (data != null) {
      try {
        list = (jsonDecode(data) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {
        list = [];
      }
    }

    var checkedRemotePending = false;
    if (isSignedIn) {
      var hasRemotePendingDuplicate = false;
      try {
        final existingInvites = await SupabaseService.instance.client
            .from('group_invites')
            .select('id')
            .eq('group_id', groupId)
            .eq('invitee_id', inviteeId)
            .eq('status', 'pending');
        checkedRemotePending = true;
        if ((existingInvites as List).isNotEmpty) {
          hasRemotePendingDuplicate = true;
        }
      } catch (e) {
        debugPrint('Supabase duplicate invite check note: $e');
      }
      if (hasRemotePendingDuplicate) {
        throw GroupActionException(
          'An invite is already waiting for $inviteeName.',
        );
      }
    }

    if (!checkedRemotePending) {
      final hasLocalPendingDuplicate = list.any(
        (e) =>
            e['group_id'] == groupId &&
            e['invitee_id'] == inviteeId &&
            (e['status'] ?? 'pending') == 'pending',
      );
      if (hasLocalPendingDuplicate) {
        throw GroupActionException(
          'An invite is already waiting for $inviteeName.',
        );
      }
    }

    final inviteId = QuestionAttempt.generateUuidV4();
    final inviterName = await _resolveCurrentUserDisplayName();

    if (isSignedIn) {
      if (!await NetworkService.isOnline()) {
        throw const GroupActionException(
          'You must be online to send a group invite.',
        );
      }
      await SupabaseService.instance.client.from('group_invites').insert({
        'id': inviteId,
        'group_id': groupId,
        'inviter_id': inviterId,
        'invitee_id': inviteeId,
        'status': 'pending',
      });
    }

    final invite = GroupInvite(
      id: inviteId,
      groupId: groupId,
      groupName: groupName,
      inviterId: inviterId,
      inviterName: inviterName,
      inviteeId: inviteeId,
      status: 'pending',
      createdAt: DateTime.now(),
    );

    list.add(invite.toJson());
    await prefs.setString(_invitesKey, jsonEncode(list));

    _inviteStreamController.add(invite);
  }

  /// Subscribe to Realtime invites for current user or broadcast (reuses single channel per key)
  static Stream<GroupInvite> getInviteStream({String? userId}) {
    final targetId = userId ?? SupabaseService.instance.currentUser?.id;
    final channelKey = targetId != null
        ? 'public:group_invites:$targetId'
        : 'public:group_invites:all';

    _inviteChannelRefCounts[channelKey] =
        (_inviteChannelRefCounts[channelKey] ?? 0) + 1;

    if (SupabaseService.instance.isInitialized &&
        !_activeInviteChannels.containsKey(channelKey)) {
      try {
        final channel = SupabaseService.instance.client
            .channel(channelKey)
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'group_invites',
              filter: targetId != null
                  ? PostgresChangeFilter(
                      type: PostgresChangeFilterType.eq,
                      column: 'invitee_id',
                      value: targetId,
                    )
                  : null,
              callback: (payload) {
                try {
                  final newRecord = payload.newRecord;
                  final invite = GroupInvite.fromJson(newRecord);
                  _inviteStreamController.add(invite);
                } catch (e) {
                  debugPrint('Realtime invite payload parse note: $e');
                }
              },
            )
            .subscribe();
        _activeInviteChannels[channelKey] = channel;
      } catch (e) {
        debugPrint('Realtime invite channel subscribe note: $e');
      }
    }

    return _inviteStreamController.stream;
  }

  /// Releases one invite screen reference and unsubscribes its Realtime channel when 0 remain.
  static Future<void> releaseInviteStream({String? userId}) async {
    final targetId = userId ?? SupabaseService.instance.currentUser?.id;
    final channelKey = targetId != null
        ? 'public:group_invites:$targetId'
        : 'public:group_invites:all';

    final remaining = (_inviteChannelRefCounts[channelKey] ?? 1) - 1;
    if (remaining > 0) {
      _inviteChannelRefCounts[channelKey] = remaining;
      return;
    }

    _inviteChannelRefCounts.remove(channelKey);
    final channel = _activeInviteChannels.remove(channelKey);
    if (channel != null && SupabaseService.instance.isInitialized) {
      try {
        await SupabaseService.instance.client.removeChannel(channel);
      } catch (e) {
        debugPrint('Realtime invite channel unsubscribe note: $e');
      }
    }
  }

  /// Get pending invites for current user
  static Future<List<GroupInvite>> getPendingInvites() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;
    final currentUserId = isSignedIn ? user.id : 'current_user';

    var localInvites = <GroupInvite>[];
    if (data != null) {
      try {
        final list = jsonDecode(data) as List<dynamic>;
        final parsed = list
            .map((e) => GroupInvite.fromJson(e as Map<String, dynamic>))
            .toList();

        const legacySeedIds = {'inv_default_1', 'inv_default_2'};
        final cleaned = parsed
            .where(
              (i) =>
                  !legacySeedIds.contains(i.id) && i.inviteeId != i.inviterId,
            )
            .toList();

        if (cleaned.length != parsed.length) {
          if (cleaned.isEmpty) {
            await prefs.remove(_invitesKey);
          } else {
            await prefs.setString(
              _invitesKey,
              jsonEncode(cleaned.map((i) => i.toJson()).toList()),
            );
          }
        }
        localInvites = cleaned;
      } catch (_) {
        localInvites = [];
      }
    }

    // Dedupe by id; local rows win on conflict.
    final mergedById = <String, GroupInvite>{};
    for (final invite in localInvites) {
      mergedById[invite.id] = invite;
    }

    if (isSignedIn) {
      try {
        final client = SupabaseService.instance.client;
        final remoteRes = await client
            .from('group_invites')
            .select('id, group_id, inviter_id, invitee_id, status, created_at')
            .eq('invitee_id', user.id)
            .eq('status', 'pending');

        final remoteRows = (remoteRes as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((row) {
              final id = row['id']?.toString();
              return id != null && id.isNotEmpty && !mergedById.containsKey(id);
            })
            .toList();

        if (remoteRows.isNotEmpty) {
          final groupIds = remoteRows
              .map((r) => r['group_id']?.toString())
              .whereType<String>()
              .where((id) => id.isNotEmpty)
              .toSet()
              .toList();
          final inviterIds = remoteRows
              .map((r) => r['inviter_id']?.toString())
              .whereType<String>()
              .where((id) => id.isNotEmpty)
              .toSet()
              .toList();

          final groupNames = <String, String>{};
          if (groupIds.isNotEmpty) {
            try {
              final groupsRes = await client
                  .from('groups')
                  .select('id, name')
                  .inFilter('id', groupIds);
              for (final raw in (groupsRes as List)) {
                final g = Map<String, dynamic>.from(raw as Map);
                final gid = g['id']?.toString();
                final gName = g['name']?.toString().trim();
                if (gid != null && gName != null && gName.isNotEmpty) {
                  groupNames[gid] = gName;
                }
              }
            } catch (e) {
              debugPrint('Supabase group names for invites note: $e');
            }
            if (groupNames.length < groupIds.length) {
              final cachedGroups = await _loadFromCache(seedDefaults: false);
              for (final g in cachedGroups) {
                groupNames.putIfAbsent(g.id, () => g.name);
              }
            }
          }

          final inviterNames = <String, String>{};
          if (inviterIds.isNotEmpty) {
            try {
              final profRes = await client
                  .from('profiles')
                  .select('id, display_name')
                  .inFilter('id', inviterIds);
              for (final raw in (profRes as List)) {
                final p = Map<String, dynamic>.from(raw as Map);
                final pid = p['id']?.toString();
                final pName = p['display_name']?.toString().trim();
                if (pid != null && pName != null && pName.isNotEmpty) {
                  inviterNames[pid] = formatInviterDisplayName(pName);
                }
              }
            } catch (e) {
              debugPrint('Supabase inviter names for invites note: $e');
            }
          }

          for (final row in remoteRows) {
            final id = row['id'] as String;
            final gid = row['group_id']?.toString() ?? '';
            final inviterId = row['inviter_id']?.toString() ?? '';
            final inviteeId = row['invitee_id']?.toString() ?? '';
            final resolvedInviterName = inviterNames[inviterId] ??
                (inviterId.length >= 8
                    ? inviterId.substring(0, 8)
                    : (inviterId.isNotEmpty ? inviterId : 'Group Admin'));

            mergedById.putIfAbsent(
              id,
              () => GroupInvite(
                id: id,
                groupId: gid,
                groupName: (row['group_name'] as String?) ??
                    groupNames[gid] ??
                    'Study Group',
                inviterId: inviterId,
                inviterName: (row['inviter_name'] as String?) ??
                    resolvedInviterName,
                inviteeId: inviteeId,
                status: row['status']?.toString() ?? 'pending',
                createdAt: row['created_at'] != null
                    ? DateTime.tryParse(row['created_at'].toString()) ??
                        DateTime.now()
                    : DateTime.now(),
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Supabase getPendingInvites note: $e');
      }
    }

    return mergedById.values
        .where(
          (i) =>
              i.status == 'pending' &&
              i.inviteeId == currentUserId &&
              i.inviterId != currentUserId,
        )
        .map(
          (i) => i.inviterName.contains('@')
              ? GroupInvite(
                  id: i.id,
                  groupId: i.groupId,
                  groupName: i.groupName,
                  inviterId: i.inviterId,
                  inviterName: formatInviterDisplayName(i.inviterName),
                  inviteeId: i.inviteeId,
                  status: i.status,
                  createdAt: i.createdAt,
                )
              : i,
        )
        .toList();
  }

  /// Respond to a group invitation (Accept / Decline)
  static Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;
    final currentUserId = isSignedIn ? user.id : 'current_user';

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    List<Map<String, dynamic>> list = [];
    if (data != null) {
      try {
        list = (jsonDecode(data) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {
        list = [];
      }
    }

    final index = list.indexWhere((e) => e['id'] == inviteId);
    Map<String, dynamic>? targetInvite = index >= 0 ? list[index] : null;

    if (targetInvite == null && isSignedIn) {
      try {
        final remoteRes = await SupabaseService.instance.client
            .from('group_invites')
            .select('id, group_id, inviter_id, invitee_id, status, created_at')
            .eq('id', inviteId);
        final rows = remoteRes as List;
        if (rows.isNotEmpty) {
          targetInvite = Map<String, dynamic>.from(rows.first as Map);
        }
      } catch (e) {
        debugPrint('Supabase respondToInvite lookup note: $e');
      }
    }

    if (targetInvite == null ||
        targetInvite['invitee_id'] != currentUserId ||
        targetInvite['inviter_id'] == currentUserId) {
      throw const GroupActionException('This invite was not sent to you.');
    }

    if (accept) {
      final groupId = targetInvite['group_id'] as String;
      await joinGroup(groupId);
    }

    if (isSignedIn) {
      await SupabaseService.instance.client.from('group_invites').update({
        'status': accept ? 'accepted' : 'declined',
      }).eq('id', inviteId);
    }

    if (index >= 0) {
      list[index]['status'] = accept ? 'accepted' : 'declined';
      await prefs.setString(_invitesKey, jsonEncode(list));
    }
  }

  /// Merges [incoming] into [existing], replacing an optimistic `msg_*` row
  /// when the corresponding server UUID row arrives (same sender + content within 10s).
  static List<GroupMessage> mergeMessageEcho(
    List<GroupMessage> existing,
    GroupMessage incoming,
  ) {
    final result = List<GroupMessage>.from(existing);
    final exactIdx = result.indexWhere((m) => m.id == incoming.id);
    if (exactIdx >= 0) {
      final prev = result[exactIdx];
      final keepPrevName = incoming.senderName == 'Student' &&
          prev.senderName.isNotEmpty &&
          prev.senderName != 'Student';
      result[exactIdx] = keepPrevName
          ? incoming.copyWith(senderName: prev.senderName)
          : incoming;
      return result;
    }

    bool isNearEcho(GroupMessage a, GroupMessage b) {
      if (a.senderId != b.senderId || a.content != b.content) return false;
      final diffMs =
          a.createdAt.toUtc().difference(b.createdAt.toUtc()).inMilliseconds.abs();
      return diffMs <= const Duration(seconds: 10).inMilliseconds;
    }

    if (!incoming.id.startsWith('msg_')) {
      final localIdx = result.indexWhere(
        (m) => m.id.startsWith('msg_') && isNearEcho(m, incoming),
      );
      if (localIdx >= 0) {
        final prev = result[localIdx];
        final keepPrevName = incoming.senderName == 'Student' &&
            prev.senderName.isNotEmpty &&
            prev.senderName != 'Student';
        result[localIdx] = keepPrevName
            ? incoming.copyWith(senderName: prev.senderName)
            : incoming;
        return result;
      }
    } else {
      final serverIdx = result.indexWhere(
        (m) => !m.id.startsWith('msg_') && isNearEcho(m, incoming),
      );
      if (serverIdx >= 0) {
        final existingServer = result[serverIdx];
        if (existingServer.senderName == 'Student' &&
            incoming.senderName.isNotEmpty &&
            incoming.senderName != 'Student') {
          result[serverIdx] = existingServer.copyWith(
            senderName: incoming.senderName,
          );
        }
        return result;
      }
    }

    result.add(incoming);
    return result;
  }

  static Future<List<GroupMessage>> _loadLocalMessages(
    String groupId, {
    String? currentUserId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('$_messagesPrefix$groupId');
    if (data == null) return [];

    try {
      final list = jsonDecode(data) as List<dynamic>;
      final parsed = list
          .map((m) => GroupMessage.fromJson(
              Map<String, dynamic>.from(m as Map),
              currentUserId: currentUserId))
          .toList();

      const seedIds = {'msg_1', 'msg_2', 'msg_3'};
      const seedSenders = {'user_maya', 'owl_bot', 'user_lucas'};
      final cleaned = parsed
          .where((m) => !(seedIds.contains(m.id) && seedSenders.contains(m.senderId)))
          .toList();

      if (cleaned.length != parsed.length) {
        if (cleaned.isEmpty) {
          await prefs.remove('$_messagesPrefix$groupId');
        } else {
          await prefs.setString(
            '$_messagesPrefix$groupId',
            jsonEncode(cleaned.map((m) => m.toJson()).toList()),
          );
        }
      }

      return cleaned;
    } catch (_) {
      return [];
    }
  }

  static int _compareMessagesOldestFirst(GroupMessage a, GroupMessage b) {
    final cmp = a.createdAt.toUtc().compareTo(b.createdAt.toUtc());
    return cmp != 0 ? cmp : a.id.compareTo(b.id);
  }

  static Future<void> _persistMessageIntoCache(
    String groupId,
    GroupMessage incoming, {
    String? currentUserId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final local = await _loadLocalMessages(groupId, currentUserId: currentUserId);
    final merged = mergeMessageEcho(local, incoming)
      ..sort(_compareMessagesOldestFirst);
    await prefs.setString(
      '$_messagesPrefix$groupId',
      jsonEncode(merged.map((m) => m.toJson()).toList()),
    );
  }

  /// Get messages for a study group.
  /// Signed-in online calls fetch from Supabase `group_messages` (newest first, paged),
  /// resolve sender `profiles.display_name`, merge with local cache (server wins on id
  /// conflict, local-only rows kept), persist locally, and return oldest-first.
  static Future<List<GroupMessage>> getGroupMessages(
    String groupId, {
    int limit = 50,
    DateTime? before,
  }) async {
    final user = SupabaseService.instance.currentUser;
    final myId = user?.id;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;
    final localMessages = await _loadLocalMessages(groupId, currentUserId: myId);

    if (isSignedIn && await NetworkService.isOnline()) {
      try {
        final client = SupabaseService.instance.client;
        var query = client
            .from('group_messages')
            .select('id, group_id, sender_id, content, created_at')
            .eq('group_id', groupId);
        if (before != null) {
          query = query.lt('created_at', before.toUtc().toIso8601String());
        }
        final remoteRaw =
            await query.order('created_at', ascending: false).limit(limit);
        final remoteRows = (remoteRaw as List)
            .map((r) => Map<String, dynamic>.from(r as Map))
            .toList();

        final senderIds = remoteRows
            .map((r) => r['sender_id']?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toSet();
        final resolvedNames = await _resolveProfileDisplayNames(senderIds);
        final currentUserDisplayName =
            senderIds.contains(myId) ? await _resolveCurrentUserDisplayName() : null;

        final remoteMessages = remoteRows.map((row) {
          final senderId = row['sender_id']?.toString() ?? '';
          String? senderName = resolvedNames[senderId];
          if (senderName == null || senderName.isEmpty) {
            if (senderId == myId && currentUserDisplayName != null) {
              senderName = currentUserDisplayName;
            } else if (row['sender_name'] != null &&
                row['sender_name'].toString().trim().isNotEmpty) {
              senderName = formatInviterDisplayName(
                row['sender_name'].toString(),
              );
            } else if (senderId.isNotEmpty) {
              senderName =
                  senderId.length >= 8 ? senderId.substring(0, 8) : senderId;
            } else {
              senderName = 'Student';
            }
          }
          final enriched = Map<String, dynamic>.from(row)
            ..['sender_name'] = senderName;
          return GroupMessage.fromJson(enriched, currentUserId: myId);
        }).toList();

        var merged = List<GroupMessage>.from(localMessages);
        for (final rm in remoteMessages) {
          merged = mergeMessageEcho(merged, rm);
        }
        merged.sort(_compareMessagesOldestFirst);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          '$_messagesPrefix$groupId',
          jsonEncode(merged.map((m) => m.toJson()).toList()),
        );

        if (before != null) {
          final cutoff = before.toUtc();
          final older = merged
              .where((m) => m.createdAt.toUtc().isBefore(cutoff))
              .toList();
          if (older.length > limit) {
            return older.sublist(older.length - limit);
          }
          return older;
        }
        return merged;
      } catch (e) {
        debugPrint('Supabase getGroupMessages fallback to local cache: $e');
      }
    }

    final sortedLocal = List<GroupMessage>.from(localMessages)
      ..sort(_compareMessagesOldestFirst);
    if (before != null) {
      final cutoff = before.toUtc();
      final older = sortedLocal
          .where((m) => m.createdAt.toUtc().isBefore(cutoff))
          .toList();
      if (older.length > limit) {
        return older.sublist(older.length - limit);
      }
      return older;
    }
    return sortedLocal;
  }

  /// Send message to a study group (Supabase-first when signed in; throws loudly on failure).
  static Future<GroupMessage> sendMessage({
    required String groupId,
    required String content,
  }) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;
    final myId = user?.id ?? 'my_user_id';
    final myName = await _resolveCurrentUserDisplayName();

    if (isSignedIn) {
      if (!await NetworkService.isOnline()) {
        throw const GroupActionException(
          'You must be online to send messages.',
        );
      }
      await SupabaseService.instance.client.from('group_messages').insert({
        'group_id': groupId,
        'sender_id': user.id,
        'content': content,
      });
    }

    final message = GroupMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}_${_localMsgSeq++}',
      groupId: groupId,
      senderId: myId,
      senderName: myName,
      content: content,
      createdAt: DateTime.now(),
      isMe: true,
    );

    await _persistMessageIntoCache(
      groupId,
      message,
      currentUserId: user?.id,
    );

    // Notify local Realtime stream listeners
    if (_messageStreams.containsKey(groupId) &&
        !_messageStreams[groupId]!.isClosed) {
      _messageStreams[groupId]!.add(message);
    }

    return message;
  }

  /// Subscribe to Realtime messages for a group (reuses single channel per groupId).
  static Stream<GroupMessage> getMessageStream(String groupId) {
    if (!_messageStreams.containsKey(groupId) ||
        _messageStreams[groupId]!.isClosed) {
      _messageStreams[groupId] = StreamController<GroupMessage>.broadcast();
    }

    _messageChannelRefCounts[groupId] =
        (_messageChannelRefCounts[groupId] ?? 0) + 1;

    // Connect to Supabase Realtime Channel once per active groupId
    if (SupabaseService.instance.isInitialized &&
        !_activeMessageChannels.containsKey(groupId)) {
      try {
        final channel = SupabaseService.instance.client
            .channel('group_messages_$groupId')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'group_messages',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'group_id',
                value: groupId,
              ),
              callback: (payload) async {
                try {
                  final newRecord = Map<String, dynamic>.from(payload.newRecord);
                  final myId = SupabaseService.instance.currentUser?.id;
                  final senderId = newRecord['sender_id']?.toString() ?? '';

                  String? senderName = newRecord['sender_name']?.toString().trim();
                  if (senderName != null && senderName.isNotEmpty) {
                    senderName = formatInviterDisplayName(senderName);
                  } else if (senderId == myId && senderId.isNotEmpty) {
                    senderName = await _resolveCurrentUserDisplayName();
                  } else if (senderId.isNotEmpty) {
                    senderName = _cachedProfileNames[senderId];
                    if (senderName == null) {
                      final fetched = await _resolveProfileDisplayNames({senderId});
                      senderName = fetched[senderId];
                    }
                    senderName ??= senderId.length >= 8
                        ? senderId.substring(0, 8)
                        : senderId;
                  }

                  if (senderName != null && senderName.isNotEmpty) {
                    newRecord['sender_name'] = senderName;
                  }

                  final msg =
                      GroupMessage.fromJson(newRecord, currentUserId: myId);
                  await _persistMessageIntoCache(
                    groupId,
                    msg,
                    currentUserId: myId,
                  );
                  final controller = _messageStreams[groupId];
                  if (controller != null && !controller.isClosed) {
                    controller.add(msg);
                  }
                } catch (e) {
                  debugPrint('Realtime message payload note: $e');
                }
              },
            )
            .subscribe();
        _activeMessageChannels[groupId] = channel;
      } catch (e) {
        debugPrint('Realtime channel subscribe note: $e');
      }
    }

    return _messageStreams[groupId]!.stream;
  }

  /// Releases one chat screen reference and unsubscribes its Realtime channel when 0 remain.
  static Future<void> releaseMessageStream(String groupId) async {
    final remaining = (_messageChannelRefCounts[groupId] ?? 1) - 1;
    if (remaining > 0) {
      _messageChannelRefCounts[groupId] = remaining;
      return;
    }

    _messageChannelRefCounts.remove(groupId);
    final channel = _activeMessageChannels.remove(groupId);
    if (channel != null && SupabaseService.instance.isInitialized) {
      try {
        await SupabaseService.instance.client.removeChannel(channel);
      } catch (e) {
        debugPrint('Realtime channel unsubscribe note: $e');
      }
    }

    final controller = _messageStreams.remove(groupId);
    if (controller != null && !controller.isClosed) {
      await controller.close();
    }
  }

  // Helper internal storage
  static Future<List<StudyGroup>> _loadAllGroups() async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (isSignedIn) {
      try {
        final client = SupabaseService.instance.client;
        final groupsResponse = await client
            .from('groups')
            .select()
            .order('created_at', ascending: false);

        final membersResponse = await client
            .from('group_members')
            .select();

        final groupsList = (groupsResponse as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final membersList = (membersResponse as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        final result = groupsList.map((g) {
          final groupId = g['id'] as String;
          final groupMembers =
              membersList.where((m) => m['group_id'] == groupId).toList();
          final isJoined = groupMembers.any((m) => m['user_id'] == user.id);
          final memberCount = groupMembers.isNotEmpty
              ? groupMembers.length
              : (g['member_count'] as int? ?? 1);

          return StudyGroup(
            id: groupId,
            name: g['name'] as String? ?? 'Study Group',
            subject: g['subject'] as String? ?? 'General',
            description: g['description'] as String? ?? '',
            createdBy: g['created_by'] as String?,
            memberCount: memberCount,
            isPublic: g['is_public'] as bool? ?? true,
            isJoined: isJoined,
          );
        }).toList();

        await _saveAllGroups(result);
        return result;
      } catch (e) {
        debugPrint('Supabase _loadAllGroups error, falling back to cache: $e');
        return _loadFromCache(seedDefaults: false);
      }
    } else {
      return _loadFromCache(seedDefaults: true);
    }
  }

  static Future<List<StudyGroup>> _loadFromCache({required bool seedDefaults}) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_allGroupsKey);
    if (data == null) {
      if (seedDefaults) {
        await _saveAllGroups(defaultGroups);
        return List<StudyGroup>.from(defaultGroups);
      }
      return [];
    }
    try {
      final list = jsonDecode(data) as List<dynamic>;
      final decoded = list.map((g) => StudyGroup.fromJson(g as Map<String, dynamic>)).toList();
      if (!seedDefaults) {
        final seedIds = defaultGroups.map((g) => g.id).toSet();
        return decoded.where((g) => !seedIds.contains(g.id)).toList();
      }
      return decoded;
    } catch (_) {
      if (seedDefaults) {
        return List<StudyGroup>.from(defaultGroups);
      }
      return [];
    }
  }

  static Future<void> _saveAllGroups(List<StudyGroup> groups) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(groups.map((g) => g.toJson()).toList());
    await prefs.setString(_allGroupsKey, data);
  }

  static Future<List<GroupMember>> _loadSignedInGroupMembers(
    StudyGroup group,
    User currentUser,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final client = SupabaseService.instance.client;

    List<Map<String, dynamic>> memberRows = [];
    try {
      final response = await client
          .from('group_members')
          .select('id, group_id, user_id, role')
          .eq('group_id', group.id);
      memberRows = (response as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      debugPrint('Supabase group_members fetch note: $e');
    }

    final userIds = <String>{};
    for (final row in memberRows) {
      final uid = row['user_id']?.toString();
      if (uid != null && uid.isNotEmpty) {
        userIds.add(uid);
      }
    }
    if (userIds.isEmpty &&
        group.createdBy != null &&
        group.createdBy!.isNotEmpty) {
      userIds.add(group.createdBy!);
    }
    if (userIds.isEmpty) {
      userIds.add(currentUser.id);
    }

    final profileNames = <String, String>{};
    try {
      final profilesResponse = await client
          .from('profiles')
          .select('id, display_name')
          .inFilter('id', userIds.toList());
      for (final raw in (profilesResponse as List)) {
        final row = Map<String, dynamic>.from(raw as Map);
        final id = row['id']?.toString();
        final displayName = row['display_name']?.toString().trim();
        if (id != null &&
            id.isNotEmpty &&
            displayName != null &&
            displayName.isNotEmpty) {
          profileNames[id] = displayName;
        }
      }
    } catch (e) {
      debugPrint('Supabase profiles fetch note for group members: $e');
    }

    String resolveMemberName(String userId) {
      final profileName = profileNames[userId];
      if (profileName != null && profileName.isNotEmpty) {
        return profileName;
      }
      if (userId == currentUser.id) {
        final metaName =
            (currentUser.userMetadata?['display_name'] as String?)?.trim();
        if (metaName != null && metaName.isNotEmpty) {
          return metaName;
        }
        final localName = prefs.getString('user_display_name')?.trim();
        if (localName != null && localName.isNotEmpty) {
          return localName;
        }
        final emailPrefix = currentUser.email?.split('@').first.trim();
        if (emailPrefix != null && emailPrefix.isNotEmpty) {
          return emailPrefix;
        }
      }
      return userId.length >= 8 ? userId.substring(0, 8) : userId;
    }

    final members = <GroupMember>[];
    final seenUserIds = <String>{};

    for (final row in memberRows) {
      final uid = row['user_id']?.toString();
      if (uid == null || uid.isEmpty || !seenUserIds.add(uid)) continue;

      final rawRole = row['role']?.toString().toLowerCase() ?? 'member';
      final isAdmin = rawRole == 'admin' || uid == group.createdBy;
      members.add(
        GroupMember(
          id: row['id']?.toString() ?? '${group.id}_$uid',
          groupId: group.id,
          userId: uid,
          name: resolveMemberName(uid),
          role: isAdmin ? 'Admin' : 'Member',
        ),
      );
    }

    if (members.isEmpty &&
        group.createdBy != null &&
        group.createdBy!.isNotEmpty) {
      final creatorId = group.createdBy!;
      seenUserIds.add(creatorId);
      members.add(
        GroupMember(
          id: '${group.id}_$creatorId',
          groupId: group.id,
          userId: creatorId,
          name: resolveMemberName(creatorId),
          role: 'Admin',
        ),
      );
    }

    if (members.isEmpty) {
      members.add(
        GroupMember(
          id: '${group.id}_${currentUser.id}',
          groupId: group.id,
          userId: currentUser.id,
          name: resolveMemberName(currentUser.id),
          role: 'Admin',
        ),
      );
    }

    members.sort((a, b) {
      if (a.role == 'Admin' && b.role != 'Admin') return -1;
      if (a.role != 'Admin' && b.role == 'Admin') return 1;
      return 0;
    });

    return members;
  }

  static Future<List<GroupMember>> _loadGuestGroupMembers(
    StudyGroup group,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final localName = prefs.getString('user_display_name')?.trim();
    final displayName =
        (localName != null && localName.isNotEmpty) ? localName : 'You';

    return [
      GroupMember(
        id: 'guest_${group.id}',
        groupId: group.id,
        userId: 'current_user',
        name: displayName,
        role: 'Admin',
      ),
    ];
  }
}
