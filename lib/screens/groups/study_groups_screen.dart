import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../models/group_message.dart';
import '../../models/study_group.dart';
import '../../services/group_service.dart';
import '../../services/network_service.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/study_components.dart';
import '../owl_chat/owl_chat_screen.dart';
import 'create_group_screen.dart';
import 'find_users_screen.dart';
import 'group_chat_screen.dart';
import 'group_detail_screen.dart';
import 'group_invites_screen.dart';

class StudyGroupsScreen extends StatefulWidget {
  const StudyGroupsScreen({super.key});

  @override
  State<StudyGroupsScreen> createState() => _StudyGroupsScreenState();
}

class _StudyGroupsScreenState extends State<StudyGroupsScreen> {
  int _selectedTab = 0; // 0: My Groups, 1: Discover
  List<StudyGroup> _myGroups = [];
  List<StudyGroup> _discoverGroups = [];
  List<GroupMessage> _primaryGroupMessages = [];
  int _pendingInvitesCount = 0;
  bool _isLoading = true;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final online = await NetworkService.isOnline();
    if (!online) {
      if (mounted) {
        setState(() {
          _isOffline = true;
          _isLoading = false;
        });
      }
      return;
    }

    _isOffline = false;
    final my = await GroupService.getMyGroups();
    final disc = await GroupService.getDiscoverGroups();
    final invites = await GroupService.getPendingInvites();
    List<GroupMessage> primaryMsgs = [];
    if (my.isNotEmpty) {
      final allMsgs = await GroupService.getGroupMessages(my.first.id);
      primaryMsgs = allMsgs.length > 2
          ? allMsgs.sublist(allMsgs.length - 2)
          : allMsgs;
    }

    if (mounted) {
      setState(() {
        _myGroups = my;
        _discoverGroups = disc;
        _primaryGroupMessages = primaryMsgs;
        _pendingInvitesCount = invites.length;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleJoin(StudyGroup group) async {
    try {
      final joined = await GroupService.joinGroup(group.id);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            joined
                ? 'Joined "${group.name}"! Added to My Groups.'
                : 'Already a member',
          ),
          backgroundColor: joined ? AppColors.success : AppColors.textSecondary,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not join group: $e'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _openGroupDetail(StudyGroup group) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GroupDetailScreen(group: group),
      ),
    );
    if (updated == true) {
      await _loadData();
    }
  }

  void _openCreateGroup() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateGroupScreen(),
      ),
    );
    await _loadData();
  }

  Future<void> _openFindUsers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _myGroups.length == 1
            ? FindUsersScreen(
                groupId: _myGroups.first.id,
                groupName: _myGroups.first.name,
              )
            : const FindUsersScreen(),
      ),
    );
    await _loadData();
  }

  void _openInvites() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GroupInvitesScreen(),
      ),
    );
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
            child: CustomScrollView(
              cacheExtent: 2500,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.md,
                    AppSpacing.pageGutter,
                    20,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Study Groups',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: context.textColor,
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Chat with Owl AI',
                              excludeSemantics: true,
                              child: Material(
                                color: Colors.transparent,
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const OwlChatScreen(),
                                      ),
                                    );
                                  },
                                  child: SizedBox(
                                    width: AppSizes.touchTargetAndroid,
                                    height: AppSizes.touchTargetAndroid,
                                    child: Image.asset(
                                      AppAssets.owlWaving,
                                      fit: BoxFit.contain,
                                      excludeFromSemantics: true,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const SizedBox(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Segment Tabs: My Groups / Discover (>=44pt touch target)
                        Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: _selectedTab == 0,
                                label: 'My Groups tab',
                                excludeSemantics: true,
                                child: Material(
                                  color: _selectedTab == 0
                                      ? (context.isDark
                                          ? AppColors.accent
                                          : AppColors.backgroundDark)
                                      : context.cardColor,
                                  borderRadius: BorderRadius.circular(22),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(22),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _selectedTab = 0);
                                    },
                                    child: Container(
                                      height: AppSizes.touchTargetIos,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(22),
                                        border: Border.all(
                                          color: _selectedTab == 0
                                              ? Colors.transparent
                                              : context.borderColor,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        'My Groups',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _selectedTab == 0
                                              ? (context.isDark
                                                  ? AppColors.textDark
                                                  : AppColors.textLight)
                                              : context.textColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: _selectedTab == 1,
                                label: 'Discover tab',
                                excludeSemantics: true,
                                child: Material(
                                  color: _selectedTab == 1
                                      ? (context.isDark
                                          ? AppColors.accent
                                          : AppColors.backgroundDark)
                                      : context.cardColor,
                                  borderRadius: BorderRadius.circular(22),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(22),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _selectedTab = 1);
                                    },
                                    child: Container(
                                      height: AppSizes.touchTargetIos,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(22),
                                        border: Border.all(
                                          color: _selectedTab == 1
                                              ? Colors.transparent
                                              : context.borderColor,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        'Discover',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _selectedTab == 1
                                              ? (context.isDark
                                                  ? AppColors.textDark
                                                  : AppColors.textLight)
                                              : context.textColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                if (_isLoading)
                  const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                else if (_isOffline)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageGutter,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: EmptyStateView(
                        icon: Icons.wifi_off_rounded,
                        title: 'No Internet Connection',
                        message:
                            'Study groups need an active internet connection to load. Please check your connection and retry.',
                        actionLabel: 'Retry',
                        onAction: () {
                          setState(() => _isLoading = true);
                          _loadData();
                        },
                      ),
                    ),
                  )
                else if (_selectedTab == 0) ...[
                  if (_myGroups.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.pageGutter,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: EmptyStateView(
                          icon: Icons.groups_outlined,
                          title: 'No groups joined yet',
                          message:
                              'Join a public study group to share materials and chat with peers.',
                          actionLabel: 'Discover Groups',
                          onAction: () {
                            setState(() => _selectedTab = 1);
                          },
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.pageGutter,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final group = _myGroups[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: _buildGroupCard(
                                title: group.name,
                                subtitle:
                                    '${group.memberCount} ${group.memberCount == 1 ? 'member' : 'members'}',
                                onTap: () => _openGroupDetail(group),
                              ),
                            );
                          },
                          childCount: _myGroups.length,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageGutter,
                        4,
                        AppSpacing.pageGutter,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Semantics(
                          button: true,
                          label: 'Open ${_myGroups.first.name} chat',
                          child: StudyCard(
                            onTap: () async {
                              final primaryGroup = _myGroups.first;
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => GroupChatScreen(
                                    groupId: primaryGroup.id,
                                    groupName: primaryGroup.name,
                                  ),
                                ),
                              );
                              await _loadData();
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_myGroups.first.name} — Chat',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: context.textColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (_primaryGroupMessages.isEmpty)
                                  Text(
                                    'No messages yet. Tap to open the chat.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: c.textSecondary,
                                    ),
                                  )
                                else
                                  ...List.generate(
                                      _primaryGroupMessages.length, (i) {
                                    final msg = _primaryGroupMessages[i];
                                    return Padding(
                                      padding:
                                          EdgeInsets.only(top: i == 0 ? 0 : 6),
                                      child: Text(
                                        '${msg.senderName}: ${msg.content}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ] else ...[
                  if (_discoverGroups.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.pageGutter,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 36,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            color: context.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Column(
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.check_circle_outline,
                                  size: 40,
                                  color: c.emeraldUi,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'You\'ve joined all public groups!',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Check My Groups to chat and study with your classmates.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: c.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.pageGutter,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final group = _discoverGroups[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: context.cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: context.borderColor),
                                ),
                                child: Row(
                                  children: [
                                    ExcludeSemantics(
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: c.amberTint,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          Icons.groups,
                                          color: c.amberDark,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            group.name,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: context.textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${group.subject}, ${group.memberCount} members',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: c.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StudyButton(
                                      label: 'Join',
                                      semanticLabel: 'Join ${group.name}',
                                      variant: StudyButtonVariant.primary,
                                      size: StudyButtonSize.sm,
                                      fullWidth: false,
                                      onPressed: () => _handleJoin(group),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          childCount: _discoverGroups.length,
                        ),
                      ),
                    ),
                ],

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.lg,
                    AppSpacing.pageGutter,
                    AppSpacing.lg,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        StudyPrimaryButton(
                          label: '+ Create Study Group',
                          semanticLabel: 'Create Study Group',
                          onPressed: _openCreateGroup,
                        ),
                        const SizedBox(height: 12),
                        StudySecondaryButton(
                          label: 'Find Users to Invite',
                          semanticLabel: 'Find Users to Invite',
                          onPressed: _openFindUsers,
                        ),
                        const SizedBox(height: 12),
                        StudySecondaryButton(
                          label: 'View Invites ($_pendingInvitesCount)',
                          semanticLabel: 'View Invites',
                          onPressed: _openInvites,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: 'Open $title',
      excludeSemantics: true,
      child: Material(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            width: double.infinity,
            height: 80,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.chevron_right,
                  color: context.textSecondaryColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
