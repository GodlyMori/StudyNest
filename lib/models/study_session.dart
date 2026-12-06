class StudySession {
  final String id;
  final String title;
  final String subject;
  final String date; // Display weekday label e.g. "Mon".."Sun"
  final DateTime? scheduledDate; // Normalized local calendar date (yyyy, mm, dd)
  final String time; // e.g. "2:00 PM – 2:30 PM"
  final String type;
  final String duration;
  final String status;
  final bool reminderEnabled;
  final int? notificationId;

  const StudySession({
    required this.id,
    required this.title,
    required this.subject,
    required this.date,
    this.scheduledDate,
    required this.time,
    this.type = 'Self Study',
    this.duration = '30 min',
    this.status = 'Upcoming',
    this.reminderEnabled = false,
    this.notificationId,
  });

  static DateTime normalizeDate(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  static String formatDateKey(DateTime dt) {
    final norm = normalizeDate(dt);
    final y = norm.year.toString().padLeft(4, '0');
    final m = norm.month.toString().padLeft(2, '0');
    final d = norm.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Extracts integer minutes from [duration] (e.g. "60 min" -> 60; fallback 30).
  int get durationMinutes {
    final match = RegExp(r'(\d+)').firstMatch(duration);
    if (match != null) {
      final parsed = int.tryParse(match.group(1)!);
      if (parsed != null && parsed > 0) return parsed;
    }
    return 30;
  }

  StudySession copyWith({
    String? id,
    String? title,
    String? subject,
    String? date,
    DateTime? scheduledDate,
    String? time,
    String? type,
    String? duration,
    String? status,
    bool? reminderEnabled,
    int? notificationId,
    bool clearNotificationId = false,
  }) {
    return StudySession(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      date: date ?? this.date,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      time: time ?? this.time,
      type: type ?? this.type,
      duration: duration ?? this.duration,
      status: status ?? this.status,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      notificationId:
          clearNotificationId ? null : (notificationId ?? this.notificationId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'date': date,
        'scheduledDate':
            scheduledDate != null ? formatDateKey(scheduledDate!) : null,
        'time': time,
        'type': type,
        'duration': duration,
        'status': status,
        'reminderEnabled': reminderEnabled,
        'notificationId': notificationId,
      };

  factory StudySession.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    final rawScheduled = json['scheduledDate'] as String?;
    if (rawScheduled != null && rawScheduled.trim().isNotEmpty) {
      final dt = DateTime.tryParse(rawScheduled.trim());
      if (dt != null) {
        parsedDate = normalizeDate(dt);
      }
    }
    return StudySession(
      id: json['id'] as String,
      title: json['title'] as String,
      subject: json['subject'] as String,
      date: json['date'] as String,
      scheduledDate: parsedDate,
      time: json['time'] as String,
      type: json['type'] as String? ?? 'Self Study',
      duration: json['duration'] as String? ?? '30 min',
      status: json['status'] as String? ?? 'Upcoming',
      reminderEnabled: json['reminderEnabled'] as bool? ?? false,
      notificationId: json['notificationId'] as int?,
    );
  }
}
