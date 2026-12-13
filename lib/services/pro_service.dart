import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_assets.dart';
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProEntitlement &&
        other.isActive == isActive &&
        other.plan == plan &&
        other.startedAt == startedAt &&
        other.renewalDate == renewalDate &&
        other.cancelled == cancelled;
  }

  @override
  int get hashCode => Object.hash(
        isActive,
        plan,
        startedAt,
        renewalDate,
        cancelled,
      );

  /// Formats [date] as "13 Dec 2026".
  static String formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }
}

enum OllieLook {
  auto,
  sitting,
  waving,
  celebrating,
  reading,
  thinking,
  sleeping,
  side,
}

extension OllieLookDetails on OllieLook {
  String get id => name;

  String get label {
    switch (this) {
      case OllieLook.auto:
        return 'Auto';
      case OllieLook.sitting:
        return 'Sitting';
      case OllieLook.waving:
        return 'Waving';
      case OllieLook.celebrating:
        return 'Celebrating';
      case OllieLook.reading:
        return 'Reading';
      case OllieLook.thinking:
        return 'Thinking';
      case OllieLook.sleeping:
        return 'Sleeping';
      case OllieLook.side:
        return 'Side';
    }
  }

  bool get isProOnly {
    switch (this) {
      case OllieLook.auto:
      case OllieLook.sitting:
      case OllieLook.waving:
        return false;
      case OllieLook.celebrating:
      case OllieLook.reading:
      case OllieLook.thinking:
      case OllieLook.sleeping:
      case OllieLook.side:
        return true;
    }
  }

  String? get assetPath {
    switch (this) {
      case OllieLook.auto:
        return null;
      case OllieLook.sitting:
        return AppAssets.owlSitting;
      case OllieLook.waving:
        return AppAssets.owlWaving;
      case OllieLook.celebrating:
        return AppAssets.owlCelebrating;
      case OllieLook.reading:
        return AppAssets.owlReading;
      case OllieLook.thinking:
        return AppAssets.owlThinking;
      case OllieLook.sleeping:
        return AppAssets.owlSleeping;
      case OllieLook.side:
        return AppAssets.owlSide;
    }
  }

  String get previewAssetPath => assetPath ?? AppAssets.owlSitting;

  static OllieLook fromId(String? raw) {
    for (final look in OllieLook.values) {
      if (look.id == raw) return look;
    }
    return OllieLook.auto;
  }
}

/// Local preview entitlement store keyed per user (or `'guest'`).
class ProService {
  ProService._();

  static const String _keyPrefix = 'pro_entitlement_';
  static const String _chatCountKeyPrefix = 'ollie_chat_count_';
  static const String _lookKeyPrefix = 'ollie_look_';
  static const int freeDailyChatLimit = 10;

  /// Reactive notifier updated whenever the active user's entitlement changes.
  static final ValueNotifier<ProEntitlement?> entitlementNotifier =
      ValueNotifier<ProEntitlement?>(null);

  /// Reactive notifier updated whenever the active user's Ollie look changes.
  static final ValueNotifier<OllieLook> lookNotifier =
      ValueNotifier<OllieLook>(OllieLook.auto);

  static String? _loadedScope;
  static String? _lookScope;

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
    _lookScope = null;
    entitlementNotifier.value = null;
    lookNotifier.value = OllieLook.auto;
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

  static String _formatLocalYyyyMmDd(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Key storing free-tier Chat with Ollie question count per user per local day.
  static String chatCountKeyFor(DateTime date, [String? userId]) =>
      '$_chatCountKeyPrefix${_effectiveUserId(userId)}_${_formatLocalYyyyMmDd(date)}';

  /// Returns how many questions [userId] has sent in Chat with Ollie on [now]'s local date.
  static Future<int> getDailyChatCount({
    String? userId,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = chatCountKeyFor(now ?? DateTime.now(), userId);
    final count = prefs.getInt(key) ?? 0;
    return count < 0 ? 0 : count;
  }

  /// Returns remaining free questions for [now]'s local calendar day (`0..10`).
  static Future<int> remainingFreeChatQuestions({
    String? userId,
    DateTime? now,
  }) async {
    final used = await getDailyChatCount(userId: userId, now: now);
    final left = freeDailyChatLimit - used;
    return left.clamp(0, freeDailyChatLimit);
  }

  /// Increments the local daily chat count by 1 and returns the updated total.
  static Future<int> incrementDailyChatCount({
    String? userId,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = chatCountKeyFor(now ?? DateTime.now(), userId);
    final next = (prefs.getInt(key) ?? 0) + 1;
    await prefs.setInt(key, next);
    return next;
  }

  /// Key storing selected Home banner Ollie look per user.
  static String lookStorageKeyFor([String? userId]) =>
      '$_lookKeyPrefix${_effectiveUserId(userId)}';

  /// Returns cached look only if it belongs to the current user and Pro eligibility.
  static OllieLook activeLookForCurrentUser([DateTime? now]) {
    if (_lookScope != _effectiveUserId()) return OllieLook.auto;
    final look = lookNotifier.value;
    if (look.isProOnly && activeEntitlementForCurrentUser(now) == null) {
      return OllieLook.auto;
    }
    return look;
  }

  /// Loads the persisted Ollie look for [userId].
  ///
  /// Fallback rule on lapsed Pro: preserves the stored look preference in
  /// SharedPreferences while resolving to [OllieLook.auto] whenever Pro is not
  /// active, so resubscribing restores the chosen Pro look automatically.
  static Future<OllieLook> loadSelectedLook({
    String? userId,
    bool? isPro,
    DateTime? now,
  }) async {
    final uid = _effectiveUserId(userId);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_lookKeyPrefix$uid');
    final stored = OllieLookDetails.fromId(raw);

    final effectiveIsPro =
        isPro ?? ((await loadEntitlement(userId: uid, now: now)) != null);
    final resolved = (stored.isProOnly && !effectiveIsPro)
        ? OllieLook.auto
        : stored;

    if (uid == _effectiveUserId()) {
      _lookScope = uid;
      lookNotifier.value = resolved;
    }
    return resolved;
  }

  /// Persists [look] for [userId] and notifies Home immediately.
  static Future<void> setSelectedLook(
    OllieLook look, {
    String? userId,
  }) async {
    final uid = _effectiveUserId(userId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_lookKeyPrefix$uid', look.id);
    if (uid == _effectiveUserId()) {
      _lookScope = uid;
      lookNotifier.value = look;
    }
  }
}
