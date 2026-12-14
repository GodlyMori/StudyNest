import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../theme/app_theme.dart';
import '../../ml/bkt_mastery.dart';
import '../../services/mastery_service.dart';
import '../../services/pro_service.dart';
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
  OllieLook _selectedLook = OllieLook.auto;
  bool _hasLoadedOnce = false;

  late final AnimationController _bobController;
  late final AnimationController _popController;
  late final Animation<double> _popScale;

  bool get _shouldAnimateIdleBob {
    if (widget.forceIdleBobForTest != null) {
      return widget.forceIdleBobForTest!;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      return false;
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

    ProService.lookNotifier.addListener(_onLookChanged);
    ProService.entitlementNotifier.addListener(_onProChanged);
    _loadHomeData();
  }

  void _onLookChanged() {
    if (!mounted) return;
    final now = (widget.nowProvider ?? DateTime.now)();
    setState(() {
      _selectedLook = ProService.activeLookForCurrentUser(now);
    });
  }

  void _onProChanged() {
    if (!mounted) return;
    final now = (widget.nowProvider ?? DateTime.now)();
    final userId = SupabaseService.instance.currentUser?.id;
    final isPro = ProService.activeEntitlementForCurrentUser(now) != null;
    ProService.loadSelectedLook(
      userId: userId,
      isPro: isPro,
      now: now,
    ).then((look) {
      if (!mounted) return;
      setState(() {
        _selectedLook = look;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shouldAnimateIdleBob) {
      if (!_bobController.isAnimating) {
        _bobController.repeat();
      }
    } else if (_bobController.isAnimating) {
      _bobController.stop();
    }
  }

  @override
  void dispose() {
    ProService.lookNotifier.removeListener(_onLookChanged);
    ProService.entitlementNotifier.removeListener(_onProChanged);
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
    final now = (widget.nowProvider ?? DateTime.now)();
    final userId = SupabaseService.instance.currentUser?.id;
    final userScope = userId ?? 'guest';
    final userDisplay =
        await SupabaseService.instance.resolveActiveUserDisplay();
    final proEntitlement = await ProService.loadEntitlement(
      userId: userId,
      now: now,
    );
    final isPro = proEntitlement?.isActiveAt(now) ?? false;
    final selectedLook = await ProService.loadSelectedLook(
      userId: userId,
      isPro: isPro,
      now: now,
    );
    final streakData = await StreakService.getCurrentStreakData(now, isPro);
    final totalXp = await XpService.getTotalXp();
    final recs = await RecommendationEngine.getRankedRecommendations();
    final due = await MasteryService.tracker.getDueTopics();

    final prefs = await SharedPreferences.getInstance();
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
        _selectedLook = selectedLook;
        _hasNotificationDot = showDot;
        _hasLoadedOnce = true;
      });
      if (lineChanged && !MediaQuery.disableAnimationsOf(context)) {
        _popController.forward(from: 0.0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyles = context.textStyles;
    final now = (widget.nowProvider ?? DateTime.now)();
    final greeting = HomeScreen.greetingForHour(now.hour);
    final topPadding = MediaQuery.paddingOf(context).top > 0 ? 10.0 : 20.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(top: topPadding, bottom: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Header: Greeting + Avatar (24px side padding per Figma 2:20)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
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
                                style: textStyles.bodySmall?.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _displayName,
                                overflow: TextOverflow.ellipsis,
                                style: textStyles.displayLarge?.copyWith(
                                  fontSize: 24,
                                  color: c.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Open profile',
                          excludeSemantics: true,
                          child: Material(
                            color: AppColors.navy,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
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
                                width: AppSizes.touchTargetIos,
                                height: AppSizes.touchTargetIos,
                                alignment: Alignment.center,
                                child: Text(
                                  _avatarInitials,
                                  style: textStyles.titleMedium?.copyWith(
                                    color: AppColors.textLight,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Streak & XP Chips Row (w=160 & w=170 at 390px, h=36, 24px side padding)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 160,
                          child: Semantics(
                            label: '$_streak-Day Streak',
                            child: Container(
                              height: 36,
                              decoration: BoxDecoration(
                                color: c.amber,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.local_fire_department, size: 18, color: c.onAmber),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '$_streak-Day Streak',
                                      key: const Key('home_streak_chip_text'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: AppTextStyles.tabular(
                                        textStyles.bodySmall!.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: c.onAmber,
                                        ),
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
                                color: c.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: c.border, width: AppBorders.hairline),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.bolt, size: 18, color: c.amberDark),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${XpService.formatXp(_totalXp)} XP',
                                      key: const Key('home_xp_chip_text'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: AppTextStyles.tabular(
                                        textStyles.bodySmall!.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: c.textPrimary,
                                        ),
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
                ),
              ),

              const SizedBox(height: 28),

              // Full-Bleed Tarsi-Inspired Centered Mascot + Dialogue Band (y=184, h=92)
              Semantics(
                button: true,
                label: 'Open chat with Ollie',
                excludeSemantics: true,
                child: Material(
                  color: c.bannerSurface,
                  child: InkWell(
                    onTap: () async {
                      HapticFeedback.lightImpact();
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
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: c.bannerBorder, width: AppBorders.hairline),
                          bottom: BorderSide(color: c.bannerBorder, width: AppBorders.hairline),
                        ),
                      ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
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
                                    scale: (!disableAnimations && _popController.isAnimating)
                                        ? _popScale.value
                                        : 1.0,
                                    child: child,
                                  ),
                                );
                              },
                              child: SizedBox(
                                key: const Key('home_owl_mascot'),
                                width: 88,
                                height: 86,
                                child: Image.asset(
                                  _selectedLook.assetPath ??
                                      _currentPrompt.assetPath,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const SizedBox(),
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Compact speech bubble with tail pointing left at Owl (hairline border, 0 shadow)
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 242),
                                child: Container(
                                  key: const Key('home_owl_bubble'),
                                  decoration: BoxDecoration(
                                    color: c.surface,
                                    borderRadius: BorderRadius.circular(AppRadii.card),
                                    border: Border.all(
                                      color: c.bannerBorder,
                                      width: AppBorders.hairline,
                                    ),
                                  ),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Positioned(
                                        left: -7,
                                        top: 20,
                                        child: CustomPaint(
                                          size: const Size(8, 14),
                                          painter: _SpeechTailPainter(color: c.surface),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: 10,
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  'Ollie',
                                                  style: textStyles.bodySmall?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                    color: c.textPrimary,
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (_hasNotificationDot)
                                                  Container(
                                                    key: const Key('home_owl_notification_dot'),
                                                    width: 12,
                                                    height: 12,
                                                    decoration: BoxDecoration(
                                                      color: c.amber,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            AnimatedSwitcher(
                                              key: const Key('home_owl_banner_line'),
                                              duration: disableAnimations
                                                  ? Duration.zero
                                                  : AppDurations.owlPop,
                                              child: Text(
                                                _currentPrompt.line,
                                                key: ValueKey(_currentPrompt.line),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: textStyles.bodySmall?.copyWith(
                                                  color: context.isDark
                                                      ? c.textSecondary
                                                      : AppColors.owlBubbleSubtitle,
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
              ),

              const SizedBox(height: 14),

              // Padded main body sections (24px side padding per Figma 2:20)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageGutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Quick Actions Header
                        Text(
                          'Quick actions',
                          style: textStyles.titleLarge?.copyWith(
                            fontSize: 18,
                            color: c.textPrimary,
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
      excludeSemantics: true,
      child: Material(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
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
              Icon(
                Icons.check_circle_outline,
                color: context.emeraldUiColor,
                size: 20,
              ),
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
      excludeSemantics: true,
      child: Material(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            HapticFeedback.selectionClick();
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
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: c.border, width: AppBorders.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 32,
            color: context.isDark ? c.amber : AppColors.navy,
          ),
          const SizedBox(height: 10),
          Text(
            'Take your first quiz to get your study plan',
            style: context.textStyles.titleMedium?.copyWith(
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete a quiz to unlock personalized topic recommendations.',
            style: context.textStyles.bodySmall?.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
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
                backgroundColor: c.amber,
                foregroundColor: c.onAmber,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.cta),
                ),
                minimumSize: const Size(180, AppSizes.buttonMinHeight),
              ),
              child: const Text(
                'Take Assessment',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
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
    HapticFeedback.lightImpact();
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

  Color _priorityColor(BuildContext context, String priority) {
    if (priority == 'High priority') return context.errorTextColor;
    if (priority == 'Medium') return context.amberAccentTextColor;
    return context.emeraldTextColor;
  }

  Widget _buildTopRecommendationCard(BuildContext context, RecommendationItem rec) {
    final isQuiz = _isQuizAction(rec);
    final semanticLabel = isQuiz ? 'Take ${rec.subject} quiz' : 'Review ${rec.subject} notes';
    final subtitle = rec.reason != null && rec.reason!.isNotEmpty
        ? rec.reason!
        : '${rec.priority}, ${rec.timeEstimate} review';

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _handleRecommendationTap(context, rec),
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 6,
                  child: Container(
                    color: _priorityColor(context, rec.priority),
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
                                color: _priorityColor(context, rec.priority),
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
      ),
    );
  }

  Widget _buildSecondaryRecommendationCard(BuildContext context, RecommendationItem rec) {
    final isQuiz = _isQuizAction(rec);
    final semanticLabel = isQuiz ? 'Take ${rec.subject} quiz' : 'Review ${rec.subject} notes';
    final subtitle = rec.reason != null && rec.reason!.isNotEmpty
        ? rec.reason!
        : 'Review notes, ${rec.timeEstimate}';

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _handleRecommendationTap(context, rec),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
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
