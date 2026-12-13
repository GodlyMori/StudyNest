import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';

enum ProPlan { monthly, yearly }

extension ProPlanDetails on ProPlan {
  String get id => this == ProPlan.monthly ? 'monthly' : 'yearly';

  String get label => this == ProPlan.monthly ? 'Monthly' : 'Yearly';

  String get price => this == ProPlan.monthly ? '₱49' : '₱399';

  String get cadence => this == ProPlan.monthly ? '/month' : '/year';

  String get manageSummary =>
      this == ProPlan.monthly ? 'Monthly, ₱49 a month' : 'Yearly, ₱399 a year';

  static ProPlan fromId(String? raw) =>
      raw == 'monthly' ? ProPlan.monthly : ProPlan.yearly;
}

/// Persisted local preview entitlement for StudyNest Pro.
class ProEntitlement {
  final bool isActive;
  final ProPlan plan;
  final DateTime startedAt;
  final DateTime renewalDate;
  final bool cancelled;

  const ProEntitlement({
    required this.isActive,
    required this.plan,
    required this.startedAt,
    required this.renewalDate,
    this.cancelled = false,
  });

  /// True while [isActive] is enabled and [now] is strictly before [renewalDate].
  /// Cancelled subscriptions stay active until the end of the current period.
  bool isActiveAt([DateTime? now]) {
    if (!isActive) return false;
    final current = now ?? DateTime.now();
    return current.isBefore(renewalDate);
  }

  ProEntitlement copyWith({
    bool? isActive,
    ProPlan? plan,
    DateTime? startedAt,
    DateTime? renewalDate,
    bool? cancelled,
  }) {
    return ProEntitlement(
      isActive: isActive ?? this.isActive,
      plan: plan ?? this.plan,
      startedAt: startedAt ?? this.startedAt,
      renewalDate: renewalDate ?? this.renewalDate,
      cancelled: cancelled ?? this.cancelled,
    );
  }

  Map<String, dynamic> toJson() => {
        'isActive': isActive,
        'plan': plan.id,
        'startedAt': startedAt.toIso8601String(),
        'renewalDate': renewalDate.toIso8601String(),
        'cancelled': cancelled,
      };

  static ProEntitlement? fromJson(Map<String, dynamic> json) {
    try {
      final isActive = json['isActive'] as bool? ?? false;
      final plan = ProPlanDetails.fromId(json['plan'] as String?);
      final startedAt = DateTime.parse(json['startedAt'] as String);
      final renewalDate = DateTime.parse(json['renewalDate'] as String);
      final cancelled = json['cancelled'] as bool? ?? false;
      return ProEntitlement(
        isActive: isActive,
        plan: plan,
        startedAt: startedAt,
        renewalDate: renewalDate,
        cancelled: cancelled,
      );
    } catch (_) {
      return null;
    }
  }

  static const List<String> _months = [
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

  /// Formats [date] as "13 Dec 2026".
  static String formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }
}

/// Local preview entitlement store keyed per user (or `'guest'`).
class ProService {
  ProService._();

  static const String _keyPrefix = 'pro_entitlement_';

  /// Reactive notifier updated whenever the active user's entitlement changes.
  static final ValueNotifier<ProEntitlement?> entitlementNotifier =
      ValueNotifier<ProEntitlement?>(null);

  static String? _loadedScope;

  static String _effectiveUserId([String? userId]) {
    final resolved = userId ?? SupabaseService.instance.currentUser?.id;
    return (resolved != null && resolved.trim().isNotEmpty)
        ? resolved.trim()
        : 'guest';
  }

  static String storageKeyFor([String? userId]) =>
      '$_keyPrefix${_effectiveUserId(userId)}';

  static DateTime _addMonths(DateTime base, int monthsToAdd) {
    final totalMonths = (base.year * 12 + (base.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay = math.min(base.day, lastDayOfMonth);
    return DateTime(
      targetYear,
      targetMonth,
      clampedDay,
      base.hour,
      base.minute,
      base.second,
      base.millisecond,
      base.microsecond,
    );
  }

  static void _publishIfMatchingScope(
    String uid,
    ProEntitlement? entitlement,
  ) {
    if (uid == _effectiveUserId()) {
      _loadedScope = uid;
      entitlementNotifier.value = entitlement;
    }
  }

  /// Clears in-memory state on sign-out or between test runs.
  static void invalidateCache() {
    _loadedScope = null;
    entitlementNotifier.value = null;
  }

  /// Returns true if the current cached entitlement matches the active user and is active.
  static bool get isCurrentActive => activeEntitlementForCurrentUser() != null;

  /// Returns the cached active entitlement if it belongs to the current user scope.
  static ProEntitlement? activeEntitlementForCurrentUser([DateTime? now]) {
    if (_loadedScope != _effectiveUserId()) return null;
    final current = entitlementNotifier.value;
    if (current == null || !current.isActiveAt(now)) return null;
    return current;
  }

  /// Loads the persisted entitlement for [userId] (or current user / guest).
  /// Returns `null` if no stored entitlement exists or if it is expired/inactive.
  static Future<ProEntitlement?> loadEntitlement({
    String? userId,
    DateTime? now,
  }) async {
    final uid = _effectiveUserId(userId);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyPrefix$uid');
    if (raw == null || raw.isEmpty) {
      _publishIfMatchingScope(uid, null);
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        _publishIfMatchingScope(uid, null);
        return null;
      }
      final parsed =
          ProEntitlement.fromJson(Map<String, dynamic>.from(decoded));
      if (parsed == null || !parsed.isActiveAt(now)) {
        _publishIfMatchingScope(uid, null);
        return null;
      }
      _publishIfMatchingScope(uid, parsed);
      return parsed;
    } catch (_) {
      _publishIfMatchingScope(uid, null);
      return null;
    }
  }

  /// Activates a preview Pro entitlement for [plan] starting at [now].
  static Future<ProEntitlement> activate(
    ProPlan plan, {
    String? userId,
    DateTime? now,
  }) async {
    final uid = _effectiveUserId(userId);
    final startedAt = now ?? DateTime.now();
    final renewalDate = plan == ProPlan.yearly
        ? _addMonths(startedAt, 12)
        : _addMonths(startedAt, 1);

    final entitlement = ProEntitlement(
      isActive: true,
      plan: plan,
      startedAt: startedAt,
      renewalDate: renewalDate,
      cancelled: false,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_keyPrefix$uid', jsonEncode(entitlement.toJson()));
    _publishIfMatchingScope(uid, entitlement);
    return entitlement;
  }

  /// Marks the current entitlement as cancelled while keeping it active until renewal.
  static Future<ProEntitlement?> cancel({
    String? userId,
    DateTime? now,
  }) async {
    final existing = await loadEntitlement(userId: userId, now: now);
    if (existing == null) return null;

    final uid = _effectiveUserId(userId);
    final updated = existing.copyWith(cancelled: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_keyPrefix$uid', jsonEncode(updated.toJson()));
    _publishIfMatchingScope(uid, updated);
    return updated;
  }

  /// Clears the cancelled flag so the preview subscription renews normally.
  static Future<ProEntitlement?> resume({
    String? userId,
    DateTime? now,
  }) async {
    final existing = await loadEntitlement(userId: userId, now: now);
    if (existing == null) return null;

    final uid = _effectiveUserId(userId);
    final updated = existing.copyWith(cancelled: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_keyPrefix$uid', jsonEncode(updated.toJson()));
    _publishIfMatchingScope(uid, updated);
    return updated;
  }

  /// Restores any existing local entitlement for [userId] (or returns `null`).
  static Future<ProEntitlement?> restore({
    String? userId,
    DateTime? now,
  }) {
    return loadEntitlement(userId: userId, now: now);
  }
}
