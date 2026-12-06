import 'dart:async';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/study_group.dart';
import '../../models/user_profile_summary.dart';
import '../../services/group_service.dart';
import '../../services/supabase_service.dart';

class FindUsersScreen extends StatefulWidget {
  final String? groupId;
  final String? groupName;

  const FindUsersScreen({
    super.key,
    this.groupId,
    this.groupName,
  });

  @override
  State<FindUsersScreen> createState() => _FindUsersScreenState();
}

class _FindUsersScreenState extends State<FindUsersScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<UserProfileSummary> _users = [];
  List<StudyGroup> _myGroups = [];
  String? _selectedGroupId;
  String? _selectedGroupName;
  final Set<String> _invitedUserIds = {};
  bool _isLoading = false;
  String _lastQuery = '';

  bool get _isSignedIn =>
      SupabaseService.instance.isInitialized &&
      SupabaseService.instance.currentUser != null;

  bool get _hasSelectedGroup =>
      _selectedGroupId != null && _selectedGroupId!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _selectedGroupId = widget.groupId;
    _selectedGroupName = widget.groupName;
    if (!_hasSelectedGroup) {
      _loadMyGroups();
    } else {
      _loadPendingInvitedUsers();
    }
    _loadInitialUsers();
  }

  Future<void> _loadPendingInvitedUsers([String? groupIdOverride]) async {
    final gId = (groupIdOverride ?? _selectedGroupId)?.trim() ?? '';
    if (gId.isEmpty) return;
    final invitedIds = await GroupService.getPendingInvitedUserIdsForGroup(gId);
    if (!mounted) return;
    setState(() {
      _invitedUserIds
        ..clear()
        ..addAll(invitedIds);
    });
  }

  Future<void> _loadMyGroups() async {
    final groups = await GroupService.getMyGroups();
    if (!mounted) return;
    setState(() {
      _myGroups = groups;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialUsers() async {
    setState(() => _isLoading = true);
    final results = await GroupService.searchUsers('a'); // initial suggestions
    if (mounted) {
      setState(() {
        _users = (results.isNotEmpty || _isSignedIn)
            ? results
            : GroupService.defaultRegisteredUsers;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    // Rebuild immediately so the clear-search icon appears without waiting for
    // the debounced search query rebuild.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    final q = query.trim();
    setState(() {
      _lastQuery = q;
      _isLoading = true;
    });

    if (q.isEmpty) {
      final initial = await GroupService.searchUsers('a');
      if (mounted) {
        setState(() {
          _users = (initial.isNotEmpty || _isSignedIn)
              ? initial
              : GroupService.defaultRegisteredUsers;
          _isLoading = false;
        });
      }
      return;
    }

    final results = await GroupService.searchUsers(q);
    if (mounted) {
      setState(() {
        _users = results;
        _isLoading = false;
      });
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _performSearch('');
  }

  Future<void> _inviteUser(UserProfileSummary user) async {
    final gId = _selectedGroupId?.trim() ?? '';
    final gName = _selectedGroupName?.trim() ?? '';
    if (gId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a study group before inviting users.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    try {
      await GroupService.inviteUser(
        groupId: gId,
        groupName: gName,
        inviteeId: user.id,
        inviteeName: user.name,
      );

      if (mounted) {
        setState(() {
          _invitedUserIds.add(user.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invited ${user.name} to $gName!'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: context.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Find Users',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input Field (debounced ~300ms)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: context.cardColor,
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: context.surfaceMutedColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.borderColor),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          labelText: 'Search students',
                          hintText: 'Search by student name…',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          color: context.textColor,
                        ),
                        onChanged: _onSearchChanged,
                      ),
                    ),
                    if (_searchController.text.isNotEmpty)
                      Semantics(
                        button: true,
                        label: 'Clear search',
                        child: GestureDetector(
                          key: const Key('find_users_clear_search_button'),
                          onTap: _clearSearch,
                          child: const Padding(
                            padding: EdgeInsets.all(4.0),
                            child: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            if (widget.groupId == null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _myGroups.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: const Text(
                          'Join or create a study group first to send invites.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        value: _selectedGroupId,
                        dropdownColor: context.cardColor,
                        decoration: InputDecoration(
                          labelText: 'Invite to group',
                          hintText: 'Choose a study group',
                          filled: true,
                          fillColor: context.cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        items: _myGroups
                            .map(
                              (g) => DropdownMenuItem<String>(
                                value: g.id,
                                child: Text(
                                  g.name,
                                  style: TextStyle(color: context.textColor),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          final picked = _myGroups.firstWhere((g) => g.id == val);
                          setState(() {
                            _selectedGroupId = picked.id;
                            _selectedGroupName = picked.name;
                            _invitedUserIds.clear();
                          });
                          _loadPendingInvitedUsers(picked.id);
                        },
                      ),
              ),
              const SizedBox(height: 12),
            ],

            // Results List or Empty State
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _users.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: context.borderColor.withOpacity(0.3),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.search_off_rounded,
                                    size: 40,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _lastQuery.isNotEmpty
                                      ? 'No students match your search'
                                      : 'No users found',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: context.textColor,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _lastQuery.isNotEmpty
                                      ? 'We couldn\'t find any registered student named "$_lastQuery".'
                                      : 'Try searching by student name.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (_lastQuery.isNotEmpty) ...[
                                  const SizedBox(height: 20),
                                  ElevatedButton(
                                    onPressed: _clearSearch,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: AppColors.textLight,
                                      minimumSize: const Size(
                                        AppSizes.touchTargetAndroid,
                                        AppSizes.touchTargetIos,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 10,
                                      ),
                                    ),
                                    child: Semantics(
                                      button: true,
                                      label: 'Clear search',
                                      child: const Text('Clear search'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          itemCount: _users.length,
                          itemBuilder: (context, index) {
                            final user = _users[index];
                            final isInvited = _invitedUserIds.contains(user.id);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: context.cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: context.borderColor),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.accent.withOpacity(0.18),
                                      child: Text(
                                        user.name.isNotEmpty ? user.name[0] : 'U',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textDark,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            user.name,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: context.textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${user.subject} • ${user.level}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    isInvited
                                        ? Semantics(
                                            button: false,
                                            label: '${user.name} already invited',
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(
                                                  AppSizes.touchTargetAndroid,
                                                  AppSizes.touchTargetIos,
                                                ),
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                side: BorderSide(color: context.borderColor),
                                              ),
                                              onPressed: null,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  ExcludeSemantics(
                                                    child: Icon(
                                                      Icons.check,
                                                      size: 14,
                                                      color: context.emeraldUiColor,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Invited',
                                                    style: TextStyle(
                                                      color: context.textSecondaryColor,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          )
                                        : _hasSelectedGroup
                                            ? ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.accent,
                                                  foregroundColor: AppColors.textDark,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  elevation: 0,
                                                  minimumSize: const Size(
                                                    AppSizes.touchTargetAndroid,
                                                    AppSizes.touchTargetIos,
                                                  ),
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 8,
                                                  ),
                                                ),
                                                onPressed: () => _inviteUser(user),
                                                child: Semantics(
                                                  button: true,
                                                  label: 'Invite ${user.name}',
                                                  child: const Text(
                                                    'Invite',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
