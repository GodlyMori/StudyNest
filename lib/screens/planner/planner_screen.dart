import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_assets.dart';
import '../../theme/app_theme.dart';
import '../../widgets/study_components.dart';
import '../../ml/bkt_mastery.dart';
import '../../models/flashcard.dart';
import '../../models/study_session.dart';
import '../../services/flashcard_service.dart';
import '../../services/mastery_service.dart';
import '../../services/notification_service.dart';
import '../../services/planner_service.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/notification_permission_dialog.dart';
import '../materials/flashcard_study_screen.dart';
import '../owl_chat/owl_chat_screen.dart';
import 'add_study_session_screen.dart';
import 'notifications_list_screen.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  static const List<String> weekDayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static DateTime getMondayOfCurrentWeek([DateTime? referenceDate]) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: today.weekday - 1));
  }

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  late int _selectedDayIndex;

  late final List<DateTime> _weekDates;
  late final List<String> _days;
  late final List<String> _dates;

  List<StudySession> _sessions = [];
  List<TopicMastery> _dueReviews = [];
  List<Flashcard> _dueFlashcards = [];
  int _studiedMinutesToday = 0;
  int _dailyGoalMinutes = PlannerService.defaultDailyGoalMinutes;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = PlannerScreen.getMondayOfCurrentWeek(today);
    _weekDates = List.generate(7, (i) => monday.add(Duration(days: i)));
    _days = _weekDates.map((d) => PlannerScreen.weekDayNames[d.weekday - 1]).toList();
    _dates = _weekDates.map((d) => d.day.toString()).toList();
    _selectedDayIndex = (today.weekday - 1).clamp(0, 6);
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    final selectedDate = _weekDates[_selectedDayIndex];
    final sessions = await PlannerService.getSessionsForDate(selectedDate);
    final due = await MasteryService.tracker.getDueTopics();
    final dueCards = await FlashcardService.getDueFlashcards();
    final studiedToday = await PlannerService.getTodayStudiedMinutes();
    final goalMinutes = await PlannerService.getDailyGoalMinutes();
    final filteredDue = due.where((m) {
      final expectedTitle = 'Review: ${m.topic}';
      return !sessions.any((s) => s.title == expectedTitle);
    }).toList();
    if (mounted) {
      setState(() {
        _sessions = sessions;
        _dueReviews = filteredDue;
        _dueFlashcards = dueCards;
        _studiedMinutesToday = studiedToday;
        _dailyGoalMinutes = goalMinutes;
        _isLoading = false;
      });
    }
  }

  Future<void> _openDueFlashcardReview() async {
    if (_dueFlashcards.isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FlashcardStudyScreen(
          title: 'Due Flashcards',
          cards: _dueFlashcards,
        ),
      ),
    );
    await _loadSessions();
  }

  Future<void> _scheduleDueReview(TopicMastery review) async {
    final selectedDate = _weekDates[_selectedDayIndex];
    final pushEnabled = await NotificationService.isPushNotificationsEnabled();
    final studyRemindersEnabled =
        await NotificationService.isStudyRemindersEnabled();

    bool reminderEnabled = false;
    String disabledReason = 'notifications not allowed';

    if (!pushEnabled) {
      disabledReason = 'push notifications disabled';
    } else if (!studyRemindersEnabled) {
      disabledReason = 'study reminders disabled';
    } else {
      final alreadyGranted = await NotificationService.isPermissionGranted();
      final alreadyRequested = await NotificationService.hasRequestedPermission();
      reminderEnabled = alreadyGranted;

      if (!alreadyGranted && !alreadyRequested && mounted) {
        reminderEnabled =
            await NotificationPermissionDialog.requestIfNeeded(context);
      }
    }

    final title = 'Review: ${review.topic}';

    await AddStudySessionScreen.createAndSaveSession(
      title: title,
      subject: review.subject,
      scheduledDate: selectedDate,
      scheduledTime: const TimeOfDay(hour: 16, minute: 0),
      reminderEnabled: reminderEnabled,
      type: 'Spaced Review',
      dayOverride: _days[_selectedDayIndex],
    );

    await _loadSessions();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reminderEnabled
                ? 'Scheduled $title for ${_days[_selectedDayIndex]}!'
                : 'Scheduled $title — reminder off, $disabledReason',
          ),
          backgroundColor:
              reminderEnabled ? AppColors.success : AppColors.textSecondary,
        ),
      );
    }
  }

  void _onDaySelected(int index) {
    setState(() {
      _selectedDayIndex = index;
      _isLoading = true;
    });
    _loadSessions();
  }

  Future<void> _openAddSessionScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddStudySessionScreen(
          initialDay: _days[_selectedDayIndex],
          initialDate: _weekDates[_selectedDayIndex],
        ),
      ),
    );

    if (result == true) {
      await _loadSessions();
    }
  }

  Future<void> _openEditSessionScreen(StudySession session) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddStudySessionScreen(
          existingSession: session,
        ),
      ),
    );

    if (result == true) {
      await _loadSessions();
    }
  }

  Future<void> _confirmDeleteSession(StudySession session) async {
    final confirmed = await showStudyConfirmDialog(
      context,
      title: 'Delete Session',
      message: 'Delete this session?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );

    if (!confirmed) return;
    await PlannerService.deleteSession(session.id);
    await _loadSessions();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted "${session.title}"'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showEditDailyGoalDialog() async {
    var selectedGoal = _dailyGoalMinutes;
    final options = [15, 30, 45, 60, 90];
    if (!options.contains(selectedGoal)) {
      options.add(selectedGoal);
      options.sort();
    }

    final saved = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Daily Study Goal'),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((mins) {
              return ChoiceChip(
                label: Text('$mins min'),
                selected: selectedGoal == mins,
                selectedColor: AppColors.accent,
                onSelected: (sel) {
                  if (sel) setDialogState(() => selectedGoal = mins);
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(
                  AppSizes.touchTargetAndroid,
                  AppSizes.touchTargetIos,
                ),
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.textDark,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(dialogContext, selectedGoal);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved != null) {
      await PlannerService.setDailyGoalMinutes(saved);
      await _loadSessions();
    }
  }

  void _openNotificationsList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationsListScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget buildSessionCard(StudySession session) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Material(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: Key('session_card_${session.id}'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => _openEditSessionScreen(session),
            onLongPress: () => _confirmDeleteSession(session),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        session.time,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: c.amberDark,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (session.reminderEnabled)
                            Padding(
                              padding: const EdgeInsets.only(right: 6.0),
                              child: ExcludeSemantics(
                                child: Icon(
                                  Icons.alarm_on,
                                  size: 14,
                                  color: c.amberDark,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceMutedColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              session.status,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.textOnMutedColor,
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Delete session',
                            excludeSemantics: true,
                            child: IconButton(
                              key: Key('delete_session_${session.id}'),
                              tooltip: 'Delete session',
                              icon: Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: context.errorTextColor,
                              ),
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                _confirmDeleteSession(session);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    session.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    session.title.contains(session.subject)
                        ? '${session.type}, ${session.duration}'
                        : '${session.subject}, ${session.type}, ${session.duration}',
                    style: TextStyle(
                      fontSize: 13,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final headerSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                        // Header with Title, Notifications Bell Icon, and Owl Mascot
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Study Schedule',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Semantics(
                                  button: true,
                                  label: 'View scheduled reminders',
                                  excludeSemantics: true,
                                  child: IconButton(
                                    tooltip: 'View scheduled reminders',
                                    icon: Icon(
                                      Icons.notifications_outlined,
                                      color: context.textColor,
                                      size: 24,
                                    ),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      _openNotificationsList();
                                    },
                                  ),
                                ),
                                const SizedBox(width: 4),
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
                                          AppAssets.owlSitting,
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
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Calendar Days Row (>=44pt tap width/height per day)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 8,
                          ),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            border: Border.all(
                              color: c.border,
                              width: AppBorders.hairline,
                            ),
                          ),
                          child: Row(
                            children: List.generate(_days.length, (index) {
                              final isSelected = _selectedDayIndex == index;
                              final date = _weekDates[index];
                              final monthName =
                                  PlannerScreen.monthNames[date.month - 1];
                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: isSelected,
                                  label:
                                      'Select ${_days[index]}, ${_dates[index]} $monthName',
                                  excludeSemantics: true,
                                  child: Material(
                                    color: isSelected
                                        ? AppColors.accent
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        _onDaySelected(index);
                                      },
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minWidth: AppSizes.touchTargetIos,
                                          minHeight: AppSizes.touchTargetAndroid,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                _days[index],
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: isSelected
                                                      ? AppColors.textDark
                                                      : context
                                                          .textSecondaryColor,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _dates[index],
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: isSelected
                                                      ? AppColors.textDark
                                                      : context.textColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Target / Goal Progress Card
                        InkWell(
                          key: const Key('planner_daily_goal_card'),
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _showEditDailyGoalDialog();
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceDark,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Daily Goal: $_dailyGoalMinutes min studied',
                                        style: AppTextStyles.tabular(
                                          const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textLight,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _dailyGoalMinutes -
                                                    _studiedMinutesToday >
                                                0
                                            ? '$_studiedMinutesToday min completed today, ${_dailyGoalMinutes - _studiedMinutesToday} min left'
                                            : '$_studiedMinutesToday min completed today, Goal reached!',
                                        style: AppTextStyles.tabular(
                                          const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textLightMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const ExcludeSemantics(
                                  child: Icon(
                                    Icons.alarm_on,
                                    color: AppColors.amber,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // SM-2 Reviews Due Section
                        if (_dueReviews.isNotEmpty ||
                            _dueFlashcards.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Reviews due',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor,
                                ),
                              ),
                              Text(
                                '${_dueReviews.length + (_dueFlashcards.isNotEmpty ? 1 : 0)} due',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: c.amberDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_dueFlashcards.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10.0),
                              child: Semantics(
                                button: true,
                                label:
                                    'Review ${_dueFlashcards.length} due flashcards',
                                child: InkWell(
                                  key: const Key('due_flashcards_card'),
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: _openDueFlashcardReview,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.cardColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: context.borderColor,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Flashcards (${_dueFlashcards.length} due)',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  color: context.textColor,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'SM-2 review ready, tap to practice',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: c.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: const Text(
                                            'Review',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textLight,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ..._dueReviews.map((review) {
                            final masteryPct = (review.mastery * 100).round();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10.0),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  _scheduleDueReview(review);
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.cardColor,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.accent.withOpacity(0.5),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${review.subject} — ${review.topic}',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: context.textColor,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Mastery $masteryPct%, review due (${review.intervalDays}d)',
                                              style: AppTextStyles.tabular(
                                                TextStyle(
                                                  fontSize: 12,
                                                  color: c.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.accent,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: const Text(
                                          '+ Add',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 16),
                        ],

                        // Sessions header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_days[_selectedDayIndex]}\'s Plan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: context.textColor,
                              ),
                            ),
                            Text(
                              '${_sessions.length} ${_sessions.length == 1 ? "session" : "sessions"}',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.textSecondaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    );

    final footerAction = StudyPrimaryButton(
      label: '+ Add Study Session',
      semanticLabel: 'Add study session',
      onPressed: _openAddSessionScreen,
    );

    final emptySection = EmptyStateView(
      icon: Icons.event_busy_rounded,
      title: 'No sessions for ${_days[_selectedDayIndex]}',
      message: 'Plan your day by adding study sessions and setting reminders.',
      actionLabel: 'Add Study Session',
      onAction: _openAddSessionScreen,
    );

    final useSliverList = !_isLoading && _sessions.length > 15;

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
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageGutter,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                buildSessionCard(_sessions[index]),
                            childCount: _sessions.length,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageGutter,
                          16,
                          AppSpacing.pageGutter,
                          24,
                        ),
                        sliver: SliverToBoxAdapter(child: footerAction),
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
                        if (_isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 30),
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        else if (_sessions.isEmpty)
                          emptySection
                        else
                          ..._sessions.map(buildSessionCard),
                        const SizedBox(height: 16),
                        footerAction,
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
