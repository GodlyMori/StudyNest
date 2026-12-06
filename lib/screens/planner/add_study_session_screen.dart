import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/study_session.dart';
import '../../services/notification_service.dart';
import '../../services/planner_service.dart';
import '../../widgets/notification_permission_dialog.dart';

class AddStudySessionScreen extends StatefulWidget {
  final String? initialDay;
  final DateTime? initialDate;
  final StudySession? existingSession;

  const AddStudySessionScreen({
    super.key,
    this.initialDay,
    this.initialDate,
    this.existingSession,
  });

  static const List<int> durationOptions = [15, 30, 45, 60, 90];

  static const List<String> typeOptions = [
    'Self Study',
    'Review',
    'Spaced Review',
    'Group Study',
    'Notes & Memorization',
  ];

  static int _sessionSeq = 0;

  static const List<String> _weekDaysList = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _monthAbbrs = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatTimeOfDay(TimeOfDay tod) {
    final hour = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    final minute = tod.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  static String formatDisplayDate(DateTime date) {
    final dayName = _weekDaysList[date.weekday - 1];
    final monthAbbr = _monthAbbrs[date.month - 1];
    return '$dayName, ${date.day} $monthAbbr ${date.year}';
  }

  /// Shared session-creation/update helper used by both the Add/Edit Study Session
  /// form and one-tap SM-2 due-review suggestions on the Planner screen.
  static Future<StudySession> createAndSaveSession({
    required String title,
    required String subject,
    required DateTime scheduledDate,
    required TimeOfDay scheduledTime,
    required bool reminderEnabled,
    String type = 'Self Study',
    int durationMinutes = 30,
    String status = 'Scheduled',
    String? dayOverride,
    String? existingId,
    int? previousNotificationId,
  }) async {
    final normalizedDate = StudySession.normalizeDate(scheduledDate);
    final dayName = dayOverride ?? _weekDaysList[normalizedDate.weekday - 1];
    final startTimeStr = formatTimeOfDay(scheduledTime);
    final totalEndMinutes =
        scheduledTime.hour * 60 + scheduledTime.minute + durationMinutes;
    final endTime = TimeOfDay(
      hour: (totalEndMinutes ~/ 60) % 24,
      minute: totalEndMinutes % 60,
    );
    final endTimeStr = formatTimeOfDay(endTime);
    final timeRangeStr = '$startTimeStr – $endTimeStr';

    final sessionId = existingId ??
        'session_${DateTime.now().millisecondsSinceEpoch}_${_sessionSeq++}';
    final notificationId = sessionId.hashCode & 0x7FFFFFFF;
    final pushEnabled = await NotificationService.isPushNotificationsEnabled();
    final studyRemindersEnabled =
        await NotificationService.isStudyRemindersEnabled();
    final effectiveReminderEnabled =
        reminderEnabled && pushEnabled && studyRemindersEnabled;

    if (previousNotificationId != null &&
        (!effectiveReminderEnabled || previousNotificationId != notificationId)) {
      await NotificationService.cancelReminder(previousNotificationId);
    }

    final session = StudySession(
      id: sessionId,
      title: title,
      subject: subject,
      date: dayName,
      scheduledDate: normalizedDate,
      time: timeRangeStr,
      type: type,
      duration: '$durationMinutes min',
      status: status,
      reminderEnabled: effectiveReminderEnabled,
      notificationId: effectiveReminderEnabled ? notificationId : null,
    );

    await PlannerService.saveSession(session);

    if (effectiveReminderEnabled) {
      final scheduledDateTime = DateTime(
        normalizedDate.year,
        normalizedDate.month,
        normalizedDate.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );

      await NotificationService.scheduleSessionReminder(
        id: notificationId,
        title: title,
        body: 'Starts at $startTimeStr for $subject',
        scheduledDateTime: scheduledDateTime,
        dateStr: formatDisplayDate(normalizedDate),
        timeStr: startTimeStr,
      );
    }

    return session;
  }

  @override
  State<AddStudySessionScreen> createState() => _AddStudySessionScreenState();
}

class _AddStudySessionScreenState extends State<AddStudySessionScreen> {
  final _titleController = TextEditingController();
  String _selectedSubject = 'Calculus';
  final List<String> _subjects = ['Calculus', 'Biology', 'History', 'Physics'];
  final List<int> _durationOptions =
      List<int>.from(AddStudySessionScreen.durationOptions);
  final List<String> _typeOptions =
      List<String>.from(AddStudySessionScreen.typeOptions);

  late DateTime _selectedDate;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 14, minute: 0); // 2:00 PM
  int _selectedDurationMinutes = 30;
  String _selectedType = 'Self Study';
  bool _isDone = false;
  bool _reminderEnabled = false;

  final List<String> _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool get _isEditing => widget.existingSession != null;

  static TimeOfDay? _parseStartTime(String timeRange) {
    final startPart = timeRange.split(RegExp(r'[–-]')).first.trim();
    final match =
        RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
            .firstMatch(startPart);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? 14;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return TimeOfDay(hour: hour % 24, minute: minute % 60);
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = StudySession.normalizeDate(now);
    final monday = today.subtract(Duration(days: today.weekday - 1));

    final existing = widget.existingSession;
    if (existing != null) {
      _titleController.text = existing.title;
      if (!_subjects.contains(existing.subject)) {
        _subjects.add(existing.subject);
      }
      _selectedSubject = existing.subject;
      if (existing.scheduledDate != null) {
        _selectedDate = existing.scheduledDate!;
      } else {
        final idx = _weekDays.indexOf(existing.date);
        _selectedDate = idx >= 0 ? monday.add(Duration(days: idx)) : today;
      }
      _selectedTime =
          _parseStartTime(existing.time) ?? const TimeOfDay(hour: 14, minute: 0);
      _selectedDurationMinutes = existing.durationMinutes;
      if (!_durationOptions.contains(_selectedDurationMinutes)) {
        _durationOptions.add(_selectedDurationMinutes);
        _durationOptions.sort();
      }
      if (!_typeOptions.contains(existing.type)) {
        _typeOptions.add(existing.type);
      }
      _selectedType = existing.type;
      _isDone = existing.status.trim().toLowerCase() == 'done' ||
          existing.status.trim().toLowerCase() == 'completed';
      _reminderEnabled = existing.reminderEnabled;
    } else if (widget.initialDate != null) {
      _selectedDate = StudySession.normalizeDate(widget.initialDate!);
    } else if (widget.initialDay != null) {
      final index = _weekDays.indexOf(widget.initialDay!);
      _selectedDate = index >= 0 ? monday.add(Duration(days: index)) : today;
    } else {
      _selectedDate = today;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    return AddStudySessionScreen.formatTimeOfDay(tod);
  }

  String _formatDisplayDate(DateTime date) {
    return AddStudySessionScreen.formatDisplayDate(date);
  }

  String _getDayName(DateTime date) {
    return _weekDays[date.weekday - 1];
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(_selectedDate.year - 1, 1, 1),
      lastDate: DateTime(_selectedDate.year + 1, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _onReminderToggleChanged(bool value) async {
    if (value) {
      final granted = await NotificationPermissionDialog.requestIfNeeded(context);
      if (mounted) {
        setState(() {
          _reminderEnabled = granted;
        });
      }
    } else {
      setState(() {
        _reminderEnabled = false;
      });
    }
  }

  Future<void> _saveSession() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a session title'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final normalizedDate = StudySession.normalizeDate(_selectedDate);
    final normalizedToday = StudySession.normalizeDate(DateTime.now());
    if (normalizedDate.isBefore(normalizedToday)) {
      final confirmPast = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Past Date Selected'),
          content: const Text(
            'This date is in the past — schedule anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.textDark,
                minimumSize: const Size(
                  AppSizes.touchTargetAndroid,
                  AppSizes.touchTargetIos,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Schedule Anyway'),
            ),
          ],
        ),
      );
      if (confirmPast != true || !mounted) return;
    }

    final dayName = _getDayName(_selectedDate);
    final status = _isEditing
        ? (_isDone
            ? 'Done'
            : (widget.existingSession!.status.toLowerCase() == 'done'
                ? 'Scheduled'
                : widget.existingSession!.status))
        : 'Scheduled';

    await AddStudySessionScreen.createAndSaveSession(
      title: title,
      subject: _selectedSubject,
      scheduledDate: _selectedDate,
      scheduledTime: _selectedTime,
      reminderEnabled: _reminderEnabled,
      type: _selectedType,
      durationMinutes: _selectedDurationMinutes,
      status: status,
      dayOverride: dayName,
      existingId: widget.existingSession?.id,
      previousNotificationId: widget.existingSession?.notificationId,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Session updated!'
                : 'Session scheduled for $dayName!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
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
          _isEditing ? 'Edit Study Session' : 'Add Study Session',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Session Title
              Text(
                'Session Title',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Session Title',
                    hintText: 'e.g. Physics Prep & Formulas',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    border: InputBorder.none,
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    color: context.textColor,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Subject Dropdown
              Text(
                'Subject',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedSubject,
                    dropdownColor: context.cardColor,
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: AppColors.textSecondary,
                    ),
                    isExpanded: true,
                    items: _subjects.map((subject) {
                      return DropdownMenuItem(
                        value: subject,
                        child: Text(
                          subject,
                          style: TextStyle(
                            fontSize: 15,
                            color: context.textColor,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedSubject = val;
                        });
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Date Field (Figma frame 43 picker)
              Text(
                'Date',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: 'Pick date',
                excludeSemantics: true,
                child: Material(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _pickDate,
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDisplayDate(_selectedDate),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: context.textColor,
                            ),
                          ),
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 20,
                            color: context.textSecondaryColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Time Field (Figma frame 44 picker)
              Text(
                'Time',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: 'Pick time',
                excludeSemantics: true,
                child: Material(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _pickTime,
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatTimeOfDay(_selectedTime),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: context.textColor,
                          ),
                        ),
                        const Icon(
                          Icons.access_time_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              ),

              const SizedBox(height: 20),

              // Session Type Dropdown
              Text(
                'Session Type',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const Key('session_type_dropdown'),
                    value: _selectedType,
                    dropdownColor: context.cardColor,
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: AppColors.textSecondary,
                    ),
                    isExpanded: true,
                    items: _typeOptions.map((typeOption) {
                      return DropdownMenuItem(
                        value: typeOption,
                        child: Text(
                          typeOption,
                          style: TextStyle(
                            fontSize: 15,
                            color: context.textColor,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedType = val;
                        });
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Duration Picker
              Text(
                'Duration',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _durationOptions.map((minutes) {
                  final selected = _selectedDurationMinutes == minutes;
                  return ChoiceChip(
                    key: Key('duration_chip_$minutes'),
                    label: Text('$minutes min'),
                    selected: selected,
                    selectedColor: AppColors.accent,
                    onSelected: (isSelected) {
                      if (isSelected) {
                        setState(() => _selectedDurationMinutes = minutes);
                      }
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),

              if (_isEditing) ...[
                Material(
                  color: context.cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: context.borderColor),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: CheckboxListTile(
                    title: Text(
                      'Mark session completed',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textColor,
                      ),
                    ),
                    value: _isDone,
                    activeColor: AppColors.success,
                    onChanged: (val) {
                      setState(() => _isDone = val ?? false);
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Reminder Toggle
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _reminderEnabled
                                ? AppColors.accent.withOpacity(0.15)
                                : AppColors.border.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _reminderEnabled
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_outlined,
                            size: 20,
                            color: _reminderEnabled
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Remind Me',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: context.textColor,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Send notification at session start time',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Semantics(
                      label: 'Remind me notification toggle',
                      child: Switch(
                        value: _reminderEnabled,
                        activeColor: AppColors.accent,
                        onChanged: _onReminderToggleChanged,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 36),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Semantics(
                  button: true,
                  label: 'Save study session',
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.textDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _saveSession,
                    child: Text(
                      _isEditing ? 'Update Session' : 'Save Session',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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
}
