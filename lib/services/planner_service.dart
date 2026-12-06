import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/study_session.dart';
import 'attempt_sync_service.dart';
import 'notification_service.dart';
import 'supabase_service.dart';

class PlannerService {
  static const String _legacySessionsKey = 'study_planner_sessions';
  static const String _sessionsKeyPrefix = 'study_planner_sessions_';
  static const String _dailyGoalMinutesKeyPrefix =
      'study_planner_daily_goal_minutes_';
  static const int defaultDailyGoalMinutes = 45;

  static const Set<String> _legacySeedIds = {
    'session_calc_checkin',
    'session_bio_flashcards',
    'session_calc_crew',
  };

  static const List<String> _weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static String _effectiveUserId([String? userId]) {
    final resolved = userId ?? SupabaseService.instance.currentUser?.id;
    return (resolved != null && resolved.trim().isNotEmpty)
        ? resolved.trim()
        : 'guest';
  }

  static String _sessionsKeyFor([String? userId]) =>
      '$_sessionsKeyPrefix${_effectiveUserId(userId)}';

  static String _dailyGoalMinutesKeyFor([String? userId]) =>
      '$_dailyGoalMinutesKeyPrefix${_effectiveUserId(userId)}';

  static DateTime? _resolveCurrentWeekWeekday(
    String rawDateLabel,
    DateTime referenceDate,
  ) {
    final lower = rawDateLabel.trim().toLowerCase();
    for (var i = 0; i < _weekDays.length; i++) {
      final abbr = _weekDays[i].toLowerCase();
      if (lower == abbr || lower.startsWith(abbr)) {
        final refDay = StudySession.normalizeDate(referenceDate);
        final monday = refDay.subtract(Duration(days: refDay.weekday - 1));
        return monday.add(Duration(days: i));
      }
    }
    return null;
  }

  /// Retrieve all stored sessions for the active (or given) user.
  /// Performs one-time cleanup of legacy Wednesday seeds, parses legacy weekday-only
  /// sessions onto the current week, and returns `[]` when empty or corrupt.
  static Future<List<StudySession>> getAllSessions({
    String? userId,
    DateTime? referenceDate,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final effectiveUid = _effectiveUserId(userId);
    final key = _sessionsKeyFor(effectiveUid);
    var data = prefs.getString(key);

    // One-time migration from legacy unscoped key for guest sessions only.
    if (data == null &&
        effectiveUid == 'guest' &&
        prefs.containsKey(_legacySessionsKey)) {
      final legacyRaw = prefs.getString(_legacySessionsKey);
      await prefs.remove(_legacySessionsKey);
      if (legacyRaw != null && legacyRaw.isNotEmpty) {
        data = legacyRaw;
        await prefs.setString(key, legacyRaw);
      }
    }

    if (data == null || data.isEmpty) {
      return [];
    }

    final ref = referenceDate ?? DateTime.now();
    try {
      final decoded = jsonDecode(data);
      if (decoded is! List) {
        await prefs.remove(key);
        return [];
      }

      var mutated = false;
      final sessions = <StudySession>[];
      for (final raw in decoded) {
        if (raw is! Map) {
          mutated = true;
          continue;
        }
        final parsed =
            StudySession.fromJson(Map<String, dynamic>.from(raw));
        if (_legacySeedIds.contains(parsed.id)) {
          mutated = true;
          continue;
        }
        if (parsed.scheduledDate == null) {
          final hydrated = _resolveCurrentWeekWeekday(parsed.date, ref);
          if (hydrated == null) {
            mutated = true;
            continue;
          }
          sessions.add(parsed.copyWith(scheduledDate: hydrated));
          mutated = true;
        } else {
          sessions.add(parsed);
        }
      }

      if (mutated) {
        if (sessions.isEmpty) {
          await prefs.remove(key);
        } else {
          await _saveAllSessions(sessions, userId: effectiveUid);
        }
      }
      return sessions;
    } catch (_) {
      await prefs.remove(key);
      return [];
    }
  }

  /// Get sessions matching a real local calendar [date] (`yyyy-mm-dd`).
  static Future<List<StudySession>> getSessionsForDate(
    DateTime date, {
    String? userId,
  }) async {
    final targetKey = StudySession.formatDateKey(date);
    final all = await getAllSessions(userId: userId, referenceDate: date);
    return all
        .where((s) =>
            s.scheduledDate != null &&
            StudySession.formatDateKey(s.scheduledDate!) == targetKey)
        .toList();
  }

  /// Get sessions for a given day (prefers exact [date] when supplied).
  static Future<List<StudySession>> getSessionsForDay(
    String dayName,
    String dayDate, {
    DateTime? date,
    String? userId,
  }) async {
    if (date != null) {
      return getSessionsForDate(date, userId: userId);
    }
    final resolved = _resolveCurrentWeekWeekday(dayName, DateTime.now());
    if (resolved == null) return [];
    return getSessionsForDate(resolved, userId: userId);
  }

  /// Add or update a session for the active (or specified) user.
  static Future<void> saveSession(
    StudySession session, {
    String? userId,
  }) async {
    final normalizedSession = session.scheduledDate != null
        ? session.copyWith(
            scheduledDate: StudySession.normalizeDate(session.scheduledDate!),
          )
        : session;
    final all = await getAllSessions(userId: userId);
    final index = all.indexWhere((s) => s.id == normalizedSession.id);
    if (index >= 0) {
      all[index] = normalizedSession;
    } else {
      all.add(normalizedSession);
    }
    await _saveAllSessions(all, userId: userId);
  }

  /// Delete a session by id and cancel any scheduled notification for it.
  static Future<void> deleteSession(
    String sessionId, {
    String? userId,
  }) async {
    final all = await getAllSessions(userId: userId);
    StudySession? removed;
    for (final s in all) {
      if (s.id == sessionId) {
        removed = s;
        break;
      }
    }
    all.removeWhere((s) => s.id == sessionId);
    await _saveAllSessions(all, userId: userId);
    if (removed?.notificationId != null) {
      await NotificationService.cancelReminder(
        removed!.notificationId!,
        userId: userId,
      );
    }
  }

  /// Configured daily study goal in minutes (defaults to 45 min/day).
  static Future<int> getDailyGoalMinutes({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt(_dailyGoalMinutesKeyFor(userId));
    if (stored == null || stored <= 0) return defaultDailyGoalMinutes;
    return stored;
  }

  /// Persist the user's daily study goal in minutes (clamped to 5..480).
  static Future<void> setDailyGoalMinutes(
    int minutes, {
    String? userId,
  }) async {
    final clamped = minutes.clamp(5, 480);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dailyGoalMinutesKeyFor(userId), clamped);
  }

  /// Computes actual minutes studied today from:
  /// 1. Quiz attempt response times logged today (`timeTakenMs`).
  /// 2. Durations of planner sessions scheduled today marked Done/Completed.
  static Future<int> getTodayStudiedMinutes({
    DateTime? now,
    String? userId,
  }) async {
    final ref = now ?? DateTime.now();
    final todayKey = StudySession.formatDateKey(ref);
    final attemptUserId = userId ?? SupabaseService.instance.currentUser?.id;

    int attemptMs = 0;
    try {
      final attempts =
          await AttemptSyncService.logger.getAttempts(userId: attemptUserId);
      for (final attempt in attempts) {
        if (attempt.timeTakenMs <= 0) continue;
        final localDate = attempt.answeredAt.toLocal();
        if (StudySession.formatDateKey(localDate) == todayKey) {
          attemptMs += attempt.timeTakenMs;
        }
      }
    } catch (_) {}

    final attemptMinutes = attemptMs > 0 ? (attemptMs / 60000).ceil() : 0;

    int doneSessionMinutes = 0;
    final todaySessions = await getSessionsForDate(ref, userId: userId);
    for (final s in todaySessions) {
      final st = s.status.trim().toLowerCase();
      if (st == 'done' || st == 'completed') {
        doneSessionMinutes += s.durationMinutes;
      }
    }

    return attemptMinutes + doneSessionMinutes;
  }

  /// Internal save helper
  static Future<void> _saveAllSessions(
    List<StudySession> sessions, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await prefs.setString(_sessionsKeyFor(userId), encoded);
  }

  /// Reset planner storage (for tests)
  static Future<void> resetToDefaults({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacySessionsKey);
    await prefs.remove(_sessionsKeyFor('guest'));
    await prefs.remove(_dailyGoalMinutesKeyFor('guest'));
    if (userId != null) {
      await prefs.remove(_sessionsKeyFor(userId));
      await prefs.remove(_dailyGoalMinutesKeyFor(userId));
    }
    final currentUid = SupabaseService.instance.currentUser?.id;
    if (currentUid != null) {
      await prefs.remove(_sessionsKeyFor(currentUid));
      await prefs.remove(_dailyGoalMinutesKeyFor(currentUid));
    }
  }
}
