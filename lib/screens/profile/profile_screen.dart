import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import '../../data/quiz_questions.dart';
import '../../ml/question_attempt.dart';
import '../../ml/topic_progress_analytics.dart';
import '../../services/attempt_sync_service.dart';
import '../../services/mastery_service.dart';
import '../../services/network_service.dart';
import '../../services/pro_service.dart';
import '../../services/streak_service.dart';
import '../../services/xp_service.dart';
import '../../services/supabase_service.dart';
import '../../services/guest_score_service.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/topic_trend_line.dart';
import '../../utils/logout_helper.dart';
import 'settings_screen.dart';
import '../pro/insights_screen.dart';
import '../pro/ollie_looks_screen.dart';
import '../pro/pro_manage_screen.dart';
import '../pro/pro_paywall_screen.dart';
import '../pro/pro_widgets.dart';
import '../pro/streak_freeze_screen.dart';
import '../quiz/quiz_screen.dart';
import '../quiz/topics_quizzes_screen.dart';

class ProfileScreen extends StatefulWidget {
  final int refreshTrigger;

  const ProfileScreen({super.key, this.refreshTrigger = 0});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _displayName = 'Guest Student';
  String _avatarInitials = 'G';
  List<Map<String, dynamic>> _quizScores = [];
  List<TopicProgressData> _topicProgressList = [];
  StreakData? _streakData;
  int _totalXp = 0;
  ProEntitlement? _proEntitlement;

  @override
  void initState() {
    super.initState();
    ProService.entitlementNotifier.addListener(_onProChanged);
    _loadProfileAndScores();
  }

  @override
  void dispose() {
    ProService.entitlementNotifier.removeListener(_onProChanged);
    super.dispose();
  }

  void _onProChanged() {
    if (!mounted) return;
    final ent = ProService.activeEntitlementForCurrentUser();
    setState(() {
      _proEntitlement = ent;
    });
    _refreshStreakForCurrentPro(ent?.isActiveAt() ?? false);
  }

  List<DateTime> _extractQuizTimestamps(List<Map<String, dynamic>> scores) {
    final quizTimestamps = <DateTime>[];
    for (final s in scores) {
      final raw = s['created_at'] ?? s['date'];
      if (raw != null) {
        try {
          quizTimestamps.add(DateTime.parse(raw.toString()).toLocal());
        } catch (_) {}
      }
    }
    return quizTimestamps;
  }

  Future<void> _refreshStreakForCurrentPro(bool isPro) async {
    final user = SupabaseService.instance.currentUser;
    final streakData = await StreakService.computeStreakData(
      completedQuizTimestamps: _extractQuizTimestamps(_quizScores),
      isPro: isPro,
      userId: user?.id,
    );
    if (mounted) {
      setState(() {
        _streakData = streakData;
      });
    }
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadProfileAndScores();
    }
  }

  Future<void> _loadProfileAndScores() async {
    final user = SupabaseService.instance.currentUser;
    final userDisplay =
        await SupabaseService.instance.resolveActiveUserDisplay();

    final scores = await GuestScoreService.getScoresForUser(userId: user?.id);

    // Load real question attempts for mastery-over-time trend lines
    var attempts = await AttemptSyncService.logger.getAttempts(userId: user?.id);
    if (attempts.isEmpty &&
        user != null &&
        SupabaseService.instance.isInitialized &&
        await NetworkService.isOnline()) {
      try {
        final rows = await SupabaseService.instance.client
            .from('question_attempts')
            .select()
            .eq('user_id', user.id)
            .order('answered_at', ascending: true);
        attempts = (rows as List)
            .map((r) => QuestionAttempt.fromJson(Map<String, dynamic>.from(r as Map)))
            .toList();
      } catch (_) {}
    }

    final masteries = await MasteryService.loadOrRebuildMasteries();

    // Build topics strictly from real user attempts / persisted mastery data.
    final seen = <String>{};
    final combinedTopics = <({String subject, String topic})>[];
    for (final a in attempts) {
      final subj = a.subject.trim();
      final topic = a.topic.trim();
      if (subj.isEmpty || topic.isEmpty) continue;
      final key = '$subj::$topic';
      if (seen.add(key)) {
        combinedTopics.add((subject: subj, topic: topic));
      }
    }
    for (final m in masteries.values) {
      final subj = m.subject.trim();
      final topic = m.topic.trim();
      if (subj.isEmpty || topic.isEmpty) continue;
      final key = '$subj::$topic';
      if (seen.add(key)) {
        combinedTopics.add((subject: subj, topic: topic));
      }
    }

    const analytics = TopicProgressAnalytics();
    final progressList = combinedTopics.map((item) {
      return analytics.computeTopicProgress(
        subject: item.subject,
        topic: item.topic,
        attempts: attempts,
      );
    }).toList();

    // Compute real consecutive-day streak and daily goal progress (Task 5.4)
    final quizTimestamps = _extractQuizTimestamps(scores);
    final proEntitlement = await ProService.loadEntitlement(userId: user?.id);
    final isPro = proEntitlement?.isActiveAt() ?? false;

    final streakData = await StreakService.computeStreakData(
      completedQuizTimestamps: quizTimestamps,
      isPro: isPro,
      userId: user?.id,
    );
    final totalXp = await XpService.getTotalXp(userId: user?.id);

    if (mounted) {
      setState(() {
        _displayName = userDisplay.displayName;
        _avatarInitials = userDisplay.initials;
        _quizScores = scores;
        _topicProgressList = progressList;
        _streakData = streakData;
        _totalXp = totalXp;
        _proEntitlement = proEntitlement;
      });
    }
  }

  void _confirmLogout() {
    confirmAndLogout(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.instance.currentUser;
    final isGuest = user == null;
    final displayName = _displayName;
    final initials = _avatarInitials;
    final level = XpService.levelFor(_totalXp);

    final c = context.colors;
    Widget buildHistoryRow(int reverseIndex) {
      final s = _quizScores[_quizScores.length - 1 - reverseIndex];
      final rawSubject = (s['subject'] as String?)?.trim();
      final title = (rawSubject != null && rawSubject.isNotEmpty)
          ? rawSubject
          : 'Quiz';
      final rawScore = s['score'];
      final rawGrade = (s['grade'] as String?)?.trim();
      final parts = <String>[
        'Recent',
        if (rawScore != null) '$rawScore%',
        if (rawGrade != null && rawGrade.isNotEmpty) rawGrade,
      ];
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: _buildQuizHistoryItem(
          context,
          title: title,
          subtitle: parts.join(', '),
        ),
      );
    }

    final headerSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                        // Top Title + Settings Icon
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Profile & Progress',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Open settings',
                              excludeSemantics: true,
                              child: IconButton(
                                tooltip: 'Open settings',
                                icon: Icon(
                                  Icons.settings_outlined,
                                  color: context.textColor,
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const SettingsScreen(),
                                    ),
                                  ).then((_) => _loadProfileAndScores());
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // User Info Row
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textLight,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayName,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: context.textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${isGuest ? "Guest" : "Student"} | Level $level | ${XpService.formatXp(_totalXp)} XP',
                                    key: const Key('profile_level_xp_text'),
                                    style: AppTextStyles.tabular(
                                      TextStyle(
                                        fontSize: 13,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Builder(
                                    builder: (context) {
                                      final streak =
                                          _streakData?.currentStreak ?? 0;
                                      final goal = _streakData?.dailyGoal ?? 1;
                                      final goalLabel =
                                          '$goal ${goal == 1 ? "quiz" : "quizzes"}/day';
                                      return Text(
                                        '$streak-Day Streak, Goal: $goalLabel',
                                        style: AppTextStyles.tabular(
                                          TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: c.emeraldText,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        _buildProEntrySection(context, c),

                        const SizedBox(height: 16),

                        // Daily Goal & Streak Freeze Card (Task 5.4)
                        _buildDailyGoalAndStreakCard(),

                        const SizedBox(height: 24),

                        // Topic Mastery & Analytics Section (Task 5.3)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Topic mastery',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Tap topic to practice',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.textSecondaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                    );

    final emptyTopicSection = EmptyStateView(
      icon: Icons.analytics_outlined,
      title: 'No topic mastery yet',
      message: 'Complete a quiz to see your mastery progress by topic.',
      actionLabel: 'Take a Quiz',
      onAction: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const TopicsQuizzesScreen(),
          ),
        ).then((_) => _loadProfileAndScores());
      },
    );

    final historyTitle = Text(
      'Quiz history',
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: context.textColor,
      ),
    );

    final emptyHistorySection = EmptyStateView(
      icon: Icons.quiz_outlined,
      title: 'No quiz history yet',
      message:
          'Complete your first quiz to track your scores, mastery, and streaks.',
      actionLabel: 'Take a Quiz',
      onAction: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const TopicsQuizzesScreen()),
        );
      },
    );

    final logoutButton = StudySecondaryButton(
      label: 'Log Out',
      isDestructive: true,
      onPressed: _confirmLogout,
    );

    final useSliverList =
        (_topicProgressList.length + _quizScores.length) > 15;

    return Scaffold(
      backgroundColor: c.scaffoldBackground,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.contentMaxWidth),
            child: useSliverList
                ? CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          AppSpacing.md,
                          AppSpacing.pageGutter,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(child: headerSection),
                      ),
                      if (_topicProgressList.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageGutter,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildTopicProgressCard(
                                  context,
                                  _topicProgressList[index],
                                ),
                              ),
                              childCount: _topicProgressList.length,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageGutter,
                          ),
                          sliver: SliverToBoxAdapter(child: emptyTopicSection),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          28,
                          AppSpacing.pageGutter,
                          14,
                        ),
                        sliver: SliverToBoxAdapter(child: historyTitle),
                      ),
                      if (_quizScores.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageGutter,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => buildHistoryRow(index),
                              childCount: _quizScores.length,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pageGutter,
                          ),
                          sliver: SliverToBoxAdapter(child: emptyHistorySection),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          32,
                          AppSpacing.pageGutter,
                          20,
                        ),
                        sliver: SliverToBoxAdapter(child: logoutButton),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageGutter,
                      vertical: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        headerSection,
                        if (_topicProgressList.isNotEmpty)
                          ..._topicProgressList.map(
                            (progress) => Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: _buildTopicProgressCard(context, progress),
                            ),
                          )
                        else
                          emptyTopicSection,
                        const SizedBox(height: 28),
                        historyTitle,
                        const SizedBox(height: 14),
                        if (_quizScores.isNotEmpty)
                          ...List.generate(_quizScores.length, buildHistoryRow)
                        else
                          emptyHistorySection,
                        const SizedBox(height: 32),
                        logoutButton,
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyGoalAndStreakCard() {
    final c = context.colors;
    final streak = _streakData?.currentStreak ?? 0;
    final todayDone = _streakData?.todayQuizzesCompleted ?? 0;
    final goal = _streakData?.dailyGoal ?? 1;
    final goalMet = todayDone >= goal;
    final freezes = _streakData?.freezesRemaining ?? 1;
    final bonusAvailable = _streakData?.proBonusFreezeAvailable ?? false;
    final isPro = _proEntitlement?.isActiveAt() ?? false;
    final canFreeze = _streakData?.canUseFreeze ?? false;

    String freezeStatusCopy;
    if (!isPro) {
      freezeStatusCopy = freezes > 0
          ? '$freezes freeze available this week'
          : 'Streak freeze used this week (0 remaining)';
    } else if (freezes > 0 && bonusAvailable) {
      freezeStatusCopy =
          '$freezes freeze available this week, plus your Pro bonus freeze';
    } else if (freezes == 0 && bonusAvailable) {
      freezeStatusCopy = 'Weekly freeze used — Pro bonus freeze available';
    } else if (freezes == 0 && !bonusAvailable) {
      freezeStatusCopy =
          'Streak freezes used — weekly resets next week, Pro bonus next month';
    } else {
      freezeStatusCopy = '$freezes freeze available this week';
    }

    return StudyCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Goal Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.amberTint,
                        borderRadius: BorderRadius.circular(AppRadii.chip),
                      ),
                      child: ExcludeSemantics(
                        child: Icon(
                          Icons.flag_outlined,
                          color: c.amberDark,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Daily Quiz Goal',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StudyBadge(
                label: goalMet ? 'Goal Met' : '$todayDone / $goal done',
                tone: goalMet ? StudyBadgeTone.emerald : StudyBadgeTone.neutral,
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Progress bar
          StudyLinearProgress(
            value: goal > 0 ? (todayDone / goal).clamp(0.0, 1.0) : 0.0,
            height: 6,
            fillColor: goalMet ? c.emerald : c.amber,
          ),

          const SizedBox(height: 8),

          Text(
            '$todayDone of $goal quizzes done today',
            key: const Key('daily_goal_progress_text'),
            style: AppTextStyles.tabular(
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: c.textSecondary,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Divider(height: 1, color: c.border),
          ),

          // Streak & Freeze Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.bolt,
                          color: c.amber,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$streak-day streak',
                          key: const Key('streak_count_text'),
                          style: AppTextStyles.tabular(
                            TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      freezeStatusCopy,
                      key: const Key('streak_freeze_remaining_text'),
                      style: TextStyle(
                        fontSize: 12,
                        color: c.textSecondary,
                      ),
                    ),
                    if (!isPro && freezes == 0) ...[
                      const SizedBox(height: 2),
                      Semantics(
                        button: true,
                        label: 'Pro adds one extra freeze a month.',
                        excludeSemantics: true,
                        child: InkWell(
                          key: const Key('pro_freeze_upsell_caption'),
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ProPaywallScreen(),
                              ),
                            ).then((_) => _loadProfileAndScores());
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppSizes.touchTargetIos,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Pro adds one extra freeze a month.',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: c.textSecondary,
                                  decoration: TextDecoration.underline,
                                  decorationColor: c.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (canFreeze) ...[
                const SizedBox(width: 8),
                ElevatedButton(
                  key: const Key('use_streak_freeze_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.isDark ? c.amber : AppColors.navy,
                    foregroundColor: context.isDark ? c.onAmber : AppColors.textLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    elevation: 0,
                    minimumSize: const Size(0, AppSizes.touchTargetIos),
                  ),
                  onPressed: () async {
                    final user = SupabaseService.instance.currentUser;
                    final success = await StreakService.spendStreakFreeze(
                      isPro: isPro,
                      userId: user?.id,
                    );
                    if (success && mounted) {
                      await _loadProfileAndScores();
                    }
                  },
                  child: const Text(
                    'Use streak freeze',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopicProgressCard(
    BuildContext context,
    TopicProgressData data,
  ) {
    final hasAttempts = data.hasAttempts;
    final masteryPercent = (data.currentMastery * 100).round();

    return Semantics(
      button: true,
      label: 'Practice ${data.topic} quiz',
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
        ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('topic_card_${data.topic}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TopicsQuizzesScreen(
                  initialTopic: data.topic,
                  initialSubject: data.subject,
                ),
              ),
            ).then((_) => _loadProfileAndScores());
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Left: Topic title and Subject
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              data.topic,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: context.textColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: context.surfaceMutedColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              data.subject,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: context.textOnMutedColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (hasAttempts)
                        Text(
                          '$masteryPercent% mastery, ${data.totalAttempts} ${data.totalAttempts == 1 ? 'attempt' : 'attempts'}',
                          style: AppTextStyles.tabular(
                            TextStyle(
                              fontSize: 12,
                              color: context.textSecondaryColor,
                            ),
                          ),
                        )
                      else
                        Text(
                          'No attempts yet',
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: context.textSecondaryColor,
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Right: Sparkline Trend Line or Empty State indicator
                if (hasAttempts) ...[
                  TopicTrendLine(
                    key: Key('topic_trend_${data.topic}'),
                    points: data.points,
                    isImproving: data.isImproving,
                  ),
                  const SizedBox(width: 8),
                ],

                const Icon(
                  Icons.arrow_forward_ios,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildQuizHistoryItem(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    return Container(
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
          Column(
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
          Semantics(
            button: true,
            label: 'Retake $title quiz',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.chip),
              onTap: () {
                HapticFeedback.lightImpact();
                final normalized = title.trim().toLowerCase();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) {
                      if (normalized == 'diagnostic') {
                        return const QuizScreen(isDiagnostic: true);
                      }
                      final parsed = QuizQuestionBank.parseSubjectAndTopic(title);
                      return QuizScreen(
                        subject: parsed.subject,
                        topic: parsed.topic,
                      );
                    },
                  ),
                ).then((_) => _loadProfileAndScores());
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSizes.touchTargetAndroid,
                  minHeight: AppSizes.touchTargetAndroid,
                ),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Text(
                    'Retake',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: context.emeraldTextColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProEntrySection(BuildContext context, StudyNestColors c) {
    final entitlement = _proEntitlement;
    final isActive = entitlement?.isActiveAt() ?? false;

    final String bannerCaption;
    if (!isActive) {
      bannerCaption =
          'Insights, unlimited chat with Ollie, streak freeze, and more.';
    } else if (entitlement!.cancelled) {
      bannerCaption =
          'Cancels on ${ProEntitlement.formatDate(entitlement.renewalDate)}';
    } else {
      bannerCaption =
          'Pro is active — renews ${ProEntitlement.formatDate(entitlement.renewalDate)}';
    }

    final actionLabel = isActive ? 'Manage' : 'Upgrade';

    void openProScreen() {
      HapticFeedback.lightImpact();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              isActive ? const ProManageScreen() : const ProPaywallScreen(),
        ),
      ).then((_) => _loadProfileAndScores());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: isActive ? 'Manage StudyNest Pro' : 'Upgrade to StudyNest Pro',
          excludeSemantics: true,
          child: Material(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(AppRadii.card),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('profile_pro_banner'),
              onTap: openProScreen,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(
                    color: AppColors.borderDark,
                    width: AppBorders.hairline,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Flexible(
                                child: Text(
                                  'StudyNest Pro',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textLight,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              ProPillBadge(),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            bannerCaption,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textLightMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Center(
                        child: Container(
                          key: const Key('profile_pro_action_pill'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(AppRadii.cta),
                          ),
                          child: Text(
                            actionLabel,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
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
        ),
        if (!isActive) ...[
          const SizedBox(height: 8),
          Text(
            'Free plan — the learning loop is yours forever.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 12),
        _buildProfileFeatureCard(
          context: context,
          cardKey: const Key('profile_insights_card'),
          semanticsLabel: 'Open Insights',
          title: 'Insights',
          subtitle: 'Mastery trends and predicted readiness',
          showProPill: !isActive,
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const InsightsScreen(),
              ),
            ).then((_) => _loadProfileAndScores());
          },
        ),
        const SizedBox(height: 12),
        _buildProfileFeatureCard(
          context: context,
          cardKey: const Key('profile_streak_freeze_card'),
          semanticsLabel: 'Open Streak freeze',
          title: 'Streak freeze',
          subtitle: 'Protect your streak on a missed day',
          showProPill: false,
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const StreakFreezeScreen(),
              ),
            ).then((_) => _loadProfileAndScores());
          },
        ),
        const SizedBox(height: 12),
        _buildProfileFeatureCard(
          context: context,
          cardKey: const Key('profile_ollie_looks_card'),
          semanticsLabel: 'Open Ollie looks',
          title: 'Ollie looks',
          subtitle: 'Choose how Ollie shows up',
          showProPill: !isActive,
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const OllieLooksScreen(),
              ),
            ).then((_) => _loadProfileAndScores());
          },
        ),
      ],
    );
  }

  Widget _buildProfileFeatureCard({
    required BuildContext context,
    required Key cardKey,
    required String semanticsLabel,
    required String title,
    required String subtitle,
    required bool showProPill,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: cardKey,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(
                color: c.border,
                width: AppBorders.hairline,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.textPrimary,
                            ),
                          ),
                          if (showProPill) ...[
                            const SizedBox(width: 8),
                            const ProPillBadge(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: c.textSecondary,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
