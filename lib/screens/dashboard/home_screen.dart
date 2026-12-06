import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../ml/bkt_mastery.dart';
import '../../services/mastery_service.dart';
import '../../services/recommendation_engine.dart';
import '../../services/streak_service.dart';
import '../../services/supabase_service.dart';
import '../../services/xp_service.dart';
import '../quiz/quiz_screen.dart';
import '../groups/study_groups_screen.dart';
import '../planner/planner_screen.dart';
import '../materials/materials_screen.dart';
import '../owl_chat/owl_chat_screen.dart';
import '../profile/profile_screen.dart';
import '../recommendations/recommendations_hub_screen.dart';

class OwlBannerPrompt {
  final String line;
  final String assetPath;
  final String contextKey;

  const OwlBannerPrompt({
    required this.line,
    required this.assetPath,
    required this.contextKey,
  });
}

class HomeScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  final int refreshTrigger;
  final DateTime Function()? nowProvider;

  /// Test hook: forces the continuous idle bob animation on/off in widget
  /// tests. Left null in production so bob runs continuously while auto-pausing
  /// under TestWidgetsFlutterBinding (preventing pumpAndSettle timeouts).
  @visibleForTesting
  final bool? forceIdleBobForTest;

  const HomeScreen({
    super.key,
    this.onNavigateTab,
    this.refreshTrigger = 0,
    this.nowProvider,
    this.forceIdleBobForTest,
  });

  /// Returns a time-aware greeting for the given hour (0–23).
  @visibleForTesting
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  static bool isQuizRecommendation(RecommendationItem rec) {
    if (rec.priority == 'Low' || (rec.mastery != null && rec.mastery! >= 0.7)) {
      return false;
    }
    return true;
  }

  /// Selects the highest-priority applicable Owl dialogue + matching pose
  /// from real student state, never repeating [lastShownLine].
  @visibleForTesting
  static OwlBannerPrompt selectBannerPrompt({
    required bool isFirstOpenToday,
    required int streak,
    required bool leveledUp,
    required int level,
    required int dueCount,
    required List<RecommendationItem> recommendations,
    required DateTime now,
    String? lastShownLine,
  }) {
    final candidates = <OwlBannerPrompt>[];
    const streakMilestones = {7, 14, 30};

    if (streakMilestones.contains(streak)) {
      candidates.add(
        OwlBannerPrompt(
          line: '$streak-day streak! Keep it burning.',
          assetPath: AppAssets.owlCelebrating,
          contextKey: 'streak_milestone',
        ),
      );
    }

    if (leveledUp) {
      candidates.add(
        OwlBannerPrompt(
          line: "Level $level! You're levelling up fast.",
          assetPath: AppAssets.owlCelebrating,
          contextKey: 'level_up',
        ),
      );
    }

    if (now.hour >= 23 || now.hour < 6) {
      candidates.add(
        const OwlBannerPrompt(
          line: 'Up late? Wrap up with one quick recap, then rest.',
          assetPath: AppAssets.owlSleeping,
          contextKey: 'late_night',
        ),
      );
    }

    if (isFirstOpenToday) {
      candidates.add(
        const OwlBannerPrompt(
          line: 'Good to see you today! Ready to learn something new?',
          assetPath: AppAssets.owlWaving,
          contextKey: 'first_open',
        ),
      );
    }

    if (dueCount > 0) {
      candidates.add(
        OwlBannerPrompt(
          line:
              "You've got $dueCount ${dueCount == 1 ? 'review' : 'reviews'} waiting. Knock ${dueCount == 1 ? 'it' : 'them'} out?",
          assetPath: AppAssets.owlReading,
          contextKey: 'reviews_due',
        ),
      );
    }

    if (recommendations.isNotEmpty) {
      final top = recommendations.first;
      if (isQuizRecommendation(top)) {
        candidates.add(
          OwlBannerPrompt(
            line:
                "Your ${top.topic} could use some love — ${top.timeEstimate} and you're back on track.",
            assetPath: AppAssets.owlThinking,
            contextKey: 'weakest_quiz',
          ),
        );
      } else {
        candidates.add(
          OwlBannerPrompt(
            line:
                'Keep ${top.topic} fresh — ${top.timeEstimate} review is ready.',
            assetPath: AppAssets.owlReading,
            contextKey: 'review_topic',
          ),
        );
      }

      if (recommendations.length > 1) {
        final next = recommendations[1];
        final nextIsQuiz = isQuizRecommendation(next);
        candidates.add(
          OwlBannerPrompt(
            line: nextIsQuiz
                ? '${next.topic} is next on your list — ready for a quick quiz?'
                : '${next.topic} is ready whenever you want a refresher.',
            assetPath: nextIsQuiz ? AppAssets.owlThinking : AppAssets.owlReading,
            contextKey: 'secondary_rec',
          ),
        );
      }
    } else {
      candidates.add(
        const OwlBannerPrompt(
          line: "Take the diagnostic and I'll build your plan.",
          assetPath: AppAssets.owlSitting,
          contextKey: 'no_plan',
        ),
      );
    }

    if (now.hour >= 6 && now.hour < 12) {
      candidates.add(
        const OwlBannerPrompt(
          line: 'Morning! One quick quiz before your day starts?',
          assetPath: AppAssets.owlWaving,
          contextKey: 'time_morning',
        ),
      );
    } else if (now.hour >= 12 && now.hour < 17) {
      candidates.add(
        const OwlBannerPrompt(
          line: 'Afternoon check-in — want to sharpen a topic?',
          assetPath: AppAssets.owlSitting,
          contextKey: 'time_afternoon',
        ),
      );
    } else {
      candidates.add(
        const OwlBannerPrompt(
          line: 'Evening wind-down — one review before bed?',
          assetPath: AppAssets.owlReading,
          contextKey: 'time_evening',
        ),
      );
    }

    candidates.add(
      const OwlBannerPrompt(
        line: "I'm here whenever you want study tips or a hint.",
        assetPath: AppAssets.owlSitting,
        contextKey: 'fallback',
      ),
    );

    return candidates.firstWhere(
      (candidate) => candidate.line != lastShownLine,
      orElse: () => candidates.first,
    );
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _streak = 0;
  int _totalXp = 0;
  String _displayName = 'Guest Student';
  String _avatarInitials = 'G';
  List<RecommendationItem> _recommendations = [];
  List<TopicMastery> _dueTopics = [];
  bool _hasNotificationDot = false;
  OwlBannerPrompt _currentPrompt = const OwlBannerPrompt(
    line: "Take the diagnostic and I'll build your plan.",
    assetPath: AppAssets.owlSitting,
    contextKey: 'initial',
  );
  bool _hasLoadedOnce = false;

  late final AnimationController _bobController;
  late final AnimationController _popController;
  late final Animation<double> _popScale;

  bool get _shouldAnimateIdleBob {
    if (widget.forceIdleBobForTest != null) {
      return widget.forceIdleBobForTest!;
    }
    return !WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
  }

  @override
  void initState() {
    super.initState();
    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (_shouldAnimateIdleBob) {
      _bobController.repeat();
    }

    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 55,
      ),
    ]).animate(_popController);

    _loadHomeData();
  }

  @override
  void dispose() {
    _bobController.dispose();
    _popController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadHomeData();
    }
  }

  Future<void> _loadHomeData() async {
    final userDisplay =
        await SupabaseService.instance.resolveActiveUserDisplay();
    final streakData = await StreakService.getCurrentStreakData();
    final totalXp = await XpService.getTotalXp();
    final recs = await RecommendationEngine.getRankedRecommendations();
    final due = await MasteryService.tracker.getDueTopics();

    final userScope =
        SupabaseService.instance.currentUser?.id ?? 'guest';
    final prefs = await SharedPreferences.getInstance();
    final now = (widget.nowProvider ?? DateTime.now)();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final openDateKey = 'home_last_open_date_$userScope';
    final lastOpenDate = prefs.getString(openDateKey);
    final isFirstOpenToday = lastOpenDate != todayKey;
    await prefs.setString(openDateKey, todayKey);

    final level = XpService.levelFor(totalXp);
    final levelPrefKey = 'home_last_seen_level_$userScope';
    final lastSeenLevel = prefs.getInt(levelPrefKey);
    final leveledUp =
        level > 1 && (lastSeenLevel == null || level > lastSeenLevel);
    await prefs.setInt(levelPrefKey, level);

    final recPrefKey = 'home_last_seen_rec_$userScope';
    final topRecSig =
        recs.isNotEmpty ? '${recs.first.subject}:${recs.first.topic}' : null;
    final lastSeenRec = prefs.getString(recPrefKey);
    final hasNewRec = topRecSig != null && topRecSig != lastSeenRec;
    if (topRecSig != null) {
      await prefs.setString(recPrefKey, topRecSig);
    }

    final lastLineKey = 'home_owl_last_line_$userScope';
    final lastShownLine = prefs.getString(lastLineKey);
    final nextPrompt = HomeScreen.selectBannerPrompt(
      isFirstOpenToday: isFirstOpenToday,
      streak: streakData.currentStreak,
      leveledUp: leveledUp,
      level: level,
      dueCount: due.length,
      recommendations: recs,
      now: now,
      lastShownLine: lastShownLine,
    );
    await prefs.setString(lastLineKey, nextPrompt.line);

    final showDot = due.isNotEmpty || hasNewRec;

    if (mounted) {
      final lineChanged =
          _hasLoadedOnce && nextPrompt.line != _currentPrompt.line;
      setState(() {
        _displayName = userDisplay.displayName;
        _avatarInitials = userDisplay.initials;
        _streak = streakData.currentStreak;
        _totalXp = totalXp;
        _recommendations = recs;
        _dueTopics = due;
        _currentPrompt = nextPrompt;
        _hasNotificationDot = showDot;
        _hasLoadedOnce = true;
      });
      if (lineChanged) {
        _popController.forward(from: 0.0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = (widget.nowProvider ?? DateTime.now)();
    final greeting = HomeScreen.greetingForHour(now.hour);
    final topPadding = MediaQuery.paddingOf(context).top > 0 ? 10.0 : 20.0;
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(top: topPadding, bottom: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Header: Greeting + Avatar (24px side padding per Figma 2:20)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: context.textSecondaryColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _displayName,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: context.textColor,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Open profile',
                      child: GestureDetector(
                        onTap: () {
                          if (widget.onNavigateTab != null) {
                            widget.onNavigateTab!(3); // Profile tab
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ProfileScreen()),
                            ).then((_) => _loadHomeData());
                          }
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _avatarInitials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Streak & XP Chips Row (w=160 & w=170 at 390px, h=36, 24px side padding)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 160,
                      child: Semantics(
                        label: '$_streak-Day Streak',
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.local_fire_department, size: 18, color: AppColors.textDark),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '$_streak-Day Streak',
                                  key: const Key('home_streak_chip_text'),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 170,
                      child: Semantics(
                        label: '${XpService.formatXp(_totalXp)} XP',
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: context.cardColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: context.borderColor),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.bolt, size: 18, color: AppColors.accent),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${XpService.formatXp(_totalXp)} XP',
                                  key: const Key('home_xp_chip_text'),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: context.textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Full-Bleed Tarsi-Inspired Centered Mascot + Dialogue Band (y=184, h=92)
              Semantics(
                button: true,
                label: 'Open Owl Chat',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const OwlChatScreen()),
                    );
                    if (mounted) {
                      setState(() {
                        _hasNotificationDot = _dueTopics.isNotEmpty;
                      });
                    }
                  },
                  child: Container(
                    key: const Key('home_owl_banner_band'),
                    width: double.infinity,
                    height: 92,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE2E8F0),
                      border: Border(
                        top: BorderSide(color: Color(0xFFCBD5E1), width: 1),
                        bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1),
                      ),
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Row(
                          key: const Key('home_owl_banner_row'),
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Animated uncropped Owl mascot (~90px inside 92px band, no rotation)
                            AnimatedBuilder(
                              animation: Listenable.merge([_bobController, _popController]),
                              builder: (context, child) {
                                final bobDy = _shouldAnimateIdleBob
                                    ? math.sin(_bobController.value * 2 * math.pi) * 2.0
                                    : 0.0;
                                return Transform.translate(
                                  offset: Offset(0, bobDy),
                                  child: Transform.scale(
                                    scale: _popController.isAnimating ? _popScale.value : 1.0,
                                    child: child,
                                  ),
                                );
                              },
                              child: SizedBox(
                                key: const Key('home_owl_mascot'),
                                width: 88,
                                height: 86,
                                child: Image.asset(
                                  _currentPrompt.assetPath,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const SizedBox(),
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Compact white speech bubble with tail pointing left at Owl
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 242),
                                child: Container(
                                  key: const Key('home_owl_bubble'),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF1E293B).withOpacity(0.08),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Positioned(
                                        left: -7,
                                        top: 20,
                                        child: CustomPaint(
                                          size: const Size(8, 14),
                                          painter: _SpeechTailPainter(color: Colors.white),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Row(
                                              children: [
                                                const Text(
                                                  'Owl',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                    color: AppColors.textDark,
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (_hasNotificationDot)
                                                  Container(
                                                    key: const Key('home_owl_notification_dot'),
                                                    width: 12,
                                                    height: 12,
                                                    decoration: const BoxDecoration(
                                                      color: AppColors.accent,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            AnimatedSwitcher(
                                              key: const Key('home_owl_banner_line'),
                                              duration: const Duration(milliseconds: 280),
                                              child: Text(
                                                _currentPrompt.line,
                                                key: ValueKey(_currentPrompt.line),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Color(0xFF475569),
                                                  height: 1.35,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Padded main body sections (24px side padding per Figma 2:20)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quick Actions Header
                    Text(
                      'Quick actions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 2x2 Grid for Quick Actions (84px card height, 12px gap)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 4,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 84,
                      ),
                      itemBuilder: (context, index) {
                        switch (index) {
                          case 0:
                            return _buildQuickActionCard(
                              context,
                              title: 'Take Assessment',
                              semanticLabel: 'Take Assessment',
                              icon: Icons.assignment_outlined,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const QuizScreen(isDiagnostic: true),
                                  ),
                                ).then((_) => _loadHomeData());
                              },
                            );
                          case 1:
                            return _buildQuickActionCard(
                              context,
                              title: 'My Study Groups',
                              semanticLabel: 'Open Study Groups',
                              icon: Icons.groups_outlined,
                              onTap: () {
                                if (widget.onNavigateTab != null) {
                                  widget.onNavigateTab!(2);
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const StudyGroupsScreen(),
                                    ),
                                  );
                                }
                              },
                            );
                          case 2:
                            return _buildQuickActionCard(
                              context,
                              title: 'Study Schedule',
                              semanticLabel: 'Open Study Schedule',
                              icon: Icons.calendar_today_outlined,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const PlannerScreen(),
                                  ),
                                );
                              },
                            );
                          default:
                            return _buildQuickActionCard(
                              context,
                              title: 'Browse Materials',
                              semanticLabel: 'Browse Materials',
                              icon: Icons.menu_book_outlined,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MaterialsScreen(),
                                  ),
                                );
                              },
                            );
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    // Reviews Due Section (SM-2 Spaced Repetition)
                    _buildReviewsDueCard(context),

                    const SizedBox(height: 16),

                    // For You Section
                    _buildForYouSection(context),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    String? semanticLabel,
  }) {
    return Semantics(
      button: true,
      label: semanticLabel ?? title,
      child: Material(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: context.textColor),
                const SizedBox(height: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.textColor,
                      ),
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

  Widget _buildReviewsDueCard(BuildContext context) {
    final count = _dueTopics.length;
    if (count == 0) {
      return Semantics(
        label: "No reviews due — you're all caught up",
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "No reviews due — you're all caught up",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.textSecondaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final label = '$count ${count == 1 ? 'review' : 'reviews'} due today';
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PlannerScreen()),
          );
          _loadHomeData();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.calendar_today,
                  color: context.textColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tap to view scheduled SM-2 reviews',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.textSecondaryColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForYouSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'For You',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'View all recommendations',
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RecommendationsHubScreen(),
                    ),
                  );
                },
                child: const Text(
                  'View all',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.accentDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_recommendations.isEmpty)
          _buildEmptyStateCard(context)
        else ...[
          _buildTopRecommendationCard(context, _recommendations[0]),
          if (_recommendations.length > 1) ...[
            const SizedBox(height: 12),
            _buildSecondaryRecommendationCard(context, _recommendations[1]),
          ],
        ],
      ],
    );
  }

  Widget _buildEmptyStateCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined, size: 36, color: context.isDark ? AppColors.accent : AppColors.primary),
          const SizedBox(height: 10),
          Text(
            'Take your first quiz to get your study plan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: context.textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete a quiz to unlock personalized topic recommendations.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: context.textSecondaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: 'Take Assessment',
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const QuizScreen(isDiagnostic: true)),
                );
                _loadHomeData();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.textDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                minimumSize: const Size(180, 44),
              ),
              child: const Text(
                'Take Assessment',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isQuizAction(RecommendationItem rec) =>
      HomeScreen.isQuizRecommendation(rec);

  void _handleRecommendationTap(BuildContext context, RecommendationItem rec) async {
    if (_isQuizAction(rec)) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QuizScreen(
            subject: rec.subject,
          ),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MaterialsScreen(
            initialTopic: rec.topic,
            initialSubject: rec.subject,
          ),
        ),
      );
    }
    _loadHomeData();
  }

  Color _priorityColor(String priority) {
    if (priority == 'High priority') return AppColors.error;
    if (priority == 'Medium') return AppColors.warning;
    return AppColors.success;
  }

  Widget _buildTopRecommendationCard(BuildContext context, RecommendationItem rec) {
    final isQuiz = _isQuizAction(rec);
    final semanticLabel = isQuiz ? 'Take ${rec.subject} quiz' : 'Review ${rec.subject} notes';
    final subtitle = rec.reason != null && rec.reason!.isNotEmpty
        ? rec.reason!
        : '${rec.priority} • ${rec.timeEstimate} review • Quiz ready';

    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: () => _handleRecommendationTap(context, rec),
        child: Container(
          constraints: const BoxConstraints(minHeight: 92),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: Container(
                  color: _priorityColor(rec.priority),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: 6),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${rec.subject} — ${rec.topic}',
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
                          const SizedBox(height: 6),
                          Text(
                            'Priority: ${rec.priority.replaceAll(' priority', '')}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _priorityColor(rec.priority),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 14.0),
                    child: Icon(Icons.chevron_right, color: context.textSecondaryColor),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryRecommendationCard(BuildContext context, RecommendationItem rec) {
    final isQuiz = _isQuizAction(rec);
    final semanticLabel = isQuiz ? 'Take ${rec.subject} quiz' : 'Review ${rec.subject} notes';
    final subtitle = rec.reason != null && rec.reason!.isNotEmpty
        ? rec.reason!
        : 'Review notes • ${rec.timeEstimate}';

    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: () => _handleRecommendationTap(context, rec),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${rec.subject} — ${rec.topic}',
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
              ),
              Icon(Icons.chevron_right, color: context.textSecondaryColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  final Color color;
  const _SpeechTailPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(8, 0)
      ..lineTo(0, 7)
      ..lineTo(8, 14)
      ..close();
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
