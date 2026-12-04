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
import 'supabase_service.dart';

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
      onlineCount: 3,
      isPublic: true,
      isJoined: true,
    ),
    const StudyGroup(
      id: 'group_bio_squad',
      name: 'Bio Study Squad',
      subject: 'Biology',
      description: 'Flashcard review, cell structure discussions, and biology notes.',
      memberCount: 8,
      onlineCount: 5,
      isPublic: true,
      isJoined: true,
    ),
    const StudyGroup(
      id: 'group_history_buffs',
      name: 'History Buffs',
      subject: 'History',
      description: 'WW2 timeline analysis and modern world history discussions.',
      memberCount: 15,
      onlineCount: 4,
      isPublic: true,
      isJoined: false,
    ),
    const StudyGroup(
      id: 'group_physics_pioneers',
      name: 'Physics Pioneers',
      subject: 'Physics',
      description: 'Newtonian mechanics, kinematics, and electromagnetism problem sets.',
      memberCount: 9,
      onlineCount: 2,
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

  // In-memory mock/active streams for live updates
  static final Map<String, StreamController<GroupMessage>> _messageStreams = {};
  static final StreamController<GroupInvite> _inviteStreamController =
      StreamController<GroupInvite>.broadcast();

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

  /// Join a group
  static Future<void> joinGroup(String groupId) async {
    final user = SupabaseService.instance.currentUser;
    final isSignedIn = SupabaseService.instance.isInitialized && user != null;

    if (isSignedIn) {
      // Persist to Supabase first; rethrows on failure (no fake local join)
      await SupabaseService.instance.client.from('group_members').insert({
        'group_id': groupId,
        'user_id': user.id,
        'role': 'member',
      });

      // Update local cache after Supabase write succeeds
      final all = await _loadFromCache(seedDefaults: false);
      final index = all.indexWhere((g) => g.id == groupId);
      if (index >= 0) {
        all[index] = all[index].copyWith(
          isJoined: true,
          memberCount: all[index].memberCount + 1,
        );
        await _saveAllGroups(all);
      }
    } else {
      // Guest: local-only cache
      final all = await _loadFromCache(seedDefaults: true);
      final index = all.indexWhere((g) => g.id == groupId);
      if (index >= 0) {
        all[index] = all[index].copyWith(
          isJoined: true,
          memberCount: all[index].memberCount + 1,
        );
        await _saveAllGroups(all);
      }
    }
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
        onlineCount: 1,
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
        onlineCount: 1,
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

  /// Search registered users by partial name (e.g. "May" -> "Maya Santos")
  static Future<List<UserProfileSummary>> searchUsers(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    // Try Supabase first if available
    if (SupabaseService.instance.isInitialized) {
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

        if (res.isNotEmpty) {
          return res
              .map((row) => UserProfileSummary.fromJson(row))
              .toList();
        }
      } catch (e) {
        debugPrint('Supabase searchUsers note: $e');
      }
    }

    // Default/fallback search against registered users list
    return defaultRegisteredUsers
        .where((u) => u.name.toLowerCase().contains(q))
        .toList();
  }

  /// Send an invite to a user for a group
  static Future<void> inviteUser({
    required String groupId,
    required String groupName,
    required String inviteeId,
    required String inviteeName,
  }) async {
    final inviteId = QuestionAttempt.generateUuidV4();
    final inviterId = SupabaseService.instance.currentUser?.id ?? 'current_user';
    final inviterName = SupabaseService.instance.currentUser?.email ?? 'You';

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

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    List<Map<String, dynamic>> list = [];
    if (data != null) {
      list = (jsonDecode(data) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    }
    list.add(invite.toJson());
    await prefs.setString(_invitesKey, jsonEncode(list));

    _inviteStreamController.add(invite);

    if (SupabaseService.instance.isInitialized) {
      try {
        await SupabaseService.instance.client.from('group_invites').insert({
          'id': inviteId,
          'group_id': groupId,
          'inviter_id': inviterId,
          'invitee_id': inviteeId,
          'status': 'pending',
        });
      } catch (e) {
        debugPrint('Supabase inviteUser note: $e');
      }
    }
  }

  /// Subscribe to Realtime invites for current user or broadcast
  static Stream<GroupInvite> getInviteStream({String? userId}) {
    if (SupabaseService.instance.isInitialized) {
      try {
        final targetId = userId ?? SupabaseService.instance.currentUser?.id;
        final channelName = targetId != null
            ? 'public:group_invites:$targetId'
            : 'public:group_invites:all';

        SupabaseService.instance.client
            .channel(channelName)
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
      } catch (e) {
        debugPrint('Realtime invite channel subscribe note: $e');
      }
    }

    return _inviteStreamController.stream;
  }

  /// Get pending invites for current user
  static Future<List<GroupInvite>> getPendingInvites() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    List<GroupInvite> result = [];

    if (data == null) {
      // Seed 2 default invites matching Figma frame 23:
      // Calculus Crew from Maya Santos, and Bio Study Squad from Jonas Reyes
      result = [
        GroupInvite(
          id: 'inv_default_1',
          groupId: 'group_calc_crew',
          groupName: 'Calculus Crew',
          inviterId: 'user_maya',
          inviterName: 'Maya Santos',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        GroupInvite(
          id: 'inv_default_2',
          groupId: 'group_bio_squad',
          groupName: 'Bio Study Squad',
          inviterId: 'user_jonas',
          inviterName: 'Jonas Reyes',
          inviteeId: 'current_user',
          status: 'pending',
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
      ];
      await prefs.setString(_invitesKey, jsonEncode(result.map((i) => i.toJson()).toList()));
      return result;
    }

    try {
      final list = jsonDecode(data) as List<dynamic>;
      result = list
          .map((e) => GroupInvite.fromJson(e as Map<String, dynamic>))
          .where((i) => i.status == 'pending')
          .toList();
      return result;
    } catch (_) {
      return [];
    }
  }

  /// Respond to a group invitation (Accept / Decline)
  static Future<void> respondToInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_invitesKey);
    if (data == null) return;

    final list = (jsonDecode(data) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    final index = list.indexWhere((e) => e['id'] == inviteId);
    if (index >= 0) {
      final targetInvite = list[index];
      targetInvite['status'] = accept ? 'accepted' : 'declined';
      await prefs.setString(_invitesKey, jsonEncode(list));

      if (accept) {
        // Add member to group
        final groupId = targetInvite['group_id'] as String;
        await joinGroup(groupId);
      }
    }

    if (SupabaseService.instance.isInitialized) {
      try {
        await SupabaseService.instance.client.from('group_invites').update({
          'status': accept ? 'accepted' : 'declined',
        }).eq('id', inviteId);
      } catch (e) {
        debugPrint('Supabase respondToInvite note: $e');
      }
    }
  }

  /// Get messages for a study group
  static Future<List<GroupMessage>> getGroupMessages(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('$_messagesPrefix$groupId');

    if (data == null) {
      return [];
    }

    try {
      final list = jsonDecode(data) as List<dynamic>;
      final myId = SupabaseService.instance.currentUser?.id;
      final parsed = list
          .map((m) => GroupMessage.fromJson(m as Map<String, dynamic>, currentUserId: myId))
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

  /// Send message to a study group
  static Future<GroupMessage> sendMessage({
    required String groupId,
    required String content,
  }) async {
    final user = SupabaseService.instance.currentUser;
    final myId = user?.id ?? 'my_user_id';
    final myName = user?.email?.split('@').first ?? 'You';

    final message = GroupMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      groupId: groupId,
      senderId: myId,
      senderName: myName,
      content: content,
      createdAt: DateTime.now(),
      isMe: true,
      isOwl: false,
    );

    // Persist locally
    final prefs = await SharedPreferences.getInstance();
    final messages = await getGroupMessages(groupId);
    messages.add(message);
    await prefs.setString(
      '$_messagesPrefix$groupId',
      jsonEncode(messages.map((m) => m.toJson()).toList()),
    );

    // Notify local Realtime stream listeners
    if (_messageStreams.containsKey(groupId)) {
      _messageStreams[groupId]!.add(message);
    }

    // Persist to Supabase if connected
    if (SupabaseService.instance.isInitialized && user != null) {
      try {
        await SupabaseService.instance.client.from('group_messages').insert({
          'group_id': groupId,
          'sender_id': user.id,
          'content': content,
        });
      } catch (e) {
        debugPrint('Supabase sendMessage note: $e');
      }
    }

    return message;
  }

  /// Subscribe to Realtime messages for a group
  static Stream<GroupMessage> getMessageStream(String groupId) {
    if (!_messageStreams.containsKey(groupId)) {
      _messageStreams[groupId] = StreamController<GroupMessage>.broadcast();
    }

    // Connect to Supabase Realtime Channel if available
    if (SupabaseService.instance.isInitialized) {
      try {
        SupabaseService.instance.client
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
              callback: (payload) {
                final newRecord = payload.newRecord;
                final myId = SupabaseService.instance.currentUser?.id;
                final msg = GroupMessage.fromJson(newRecord, currentUserId: myId);
                _messageStreams[groupId]?.add(msg);
              },
            )
            .subscribe();
      } catch (e) {
        debugPrint('Realtime channel subscribe note: $e');
      }
    }

    return _messageStreams[groupId]!.stream;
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
            onlineCount: g['online_count'] as int? ?? 1,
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
    if (group.createdBy != null && group.createdBy!.isNotEmpty) {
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

    if (group.createdBy != null &&
        group.createdBy!.isNotEmpty &&
        !seenUserIds.contains(group.createdBy)) {
      final creatorId = group.createdBy!;
      seenUserIds.add(creatorId);
      members.insert(
        0,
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
