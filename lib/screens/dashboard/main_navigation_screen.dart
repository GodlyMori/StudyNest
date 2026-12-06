import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../services/attempt_sync_service.dart';
import 'home_screen.dart';
import '../quiz/topics_quizzes_screen.dart';
import '../groups/study_groups_screen.dart';
import '../profile/profile_screen.dart';
import '../owl_chat/owl_chat_screen.dart';
import '../../constants/app_assets.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;
  int _homeRefreshTrigger = 0;
  int _profileRefreshTrigger = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex = widget.initialIndex;
    AttemptSyncService.logger.syncOutbox();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AttemptSyncService.logger.syncOutbox();
    }
  }

  void _onTabSelected(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
      if (index == 0) {
        _homeRefreshTrigger++;
      } else if (index == 3) {
        _profileRefreshTrigger++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(
        onNavigateTab: _onTabSelected,
        refreshTrigger: _homeRefreshTrigger,
      ),
      const TopicsQuizzesScreen(),
      const StudyGroupsScreen(),
      ProfileScreen(refreshTrigger: _profileRefreshTrigger),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      floatingActionButton: Semantics(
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
                MaterialPageRoute(builder: (context) => const OwlChatScreen()),
              );
            },
            child: Tooltip(
              message: 'Chat with Owl AI',
              child: SizedBox(
                width: 60,
                height: 60,
                child: Image.asset(
                  AppAssets.owlThinking,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            color: context.cardColor,
            border: Border(
              top: BorderSide(color: context.borderColor, width: 1),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, 'Home', Icons.home_filled),
              _buildNavItem(1, 'Quizzes', Icons.quiz_outlined),
              _buildNavItem(2, 'Groups', Icons.groups_outlined),
              _buildNavItem(3, 'Profile', Icons.person_outline),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData icon) {
    final isSelected = _currentIndex == index;
    final activeFg = context.textColor;
    final inactiveFg = context.textSecondaryColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label tab',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.chip),
          onTap: () => _onTabSelected(index),
          child: SizedBox(
            width: 72,
            height: 74,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Active indicator bar from Figma
                Container(
                  width: 20,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? context.amberAccentTextColor
                        : context.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
                Icon(
                  icon,
                  size: 20,
                  color: isSelected ? activeFg : inactiveFg,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? activeFg : inactiveFg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
