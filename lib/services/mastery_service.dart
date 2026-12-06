import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ml/bkt_mastery.dart';
import '../ml/mastery_store.dart';
import '../ml/question_attempt.dart';
import 'attempt_sync_service.dart';
import 'network_service.dart';
import 'recommendation_engine.dart';
import 'supabase_service.dart';

/// [MasteryStorage] backed by [SharedPreferences] for on-device caching.
class SharedPreferencesMasteryStorage implements MasteryStorage {
  static const String guestMasteryKey = 'guest_topic_mastery';
  static const String userMasteryPrefix = 'user_topic_mastery_';

  String _keyForUser(String? userId) =>
      userId == null ? guestMasteryKey : '$userMasteryPrefix$userId';

  @override
  Future<Map<String, TopicMastery>> loadTopicMasteries(String? userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyForUser(userId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map;
      final result = <String, TopicMastery>{};
      decoded.forEach((k, v) {
        result[k as String] = TopicMastery.fromJson(
          Map<String, dynamic>.from(v as Map),
        );
      });
      return result;
    } catch (e) {
      debugPrint('Error decoding topic mastery for $userId: $e');
      return {};
    }
  }

  @override
  Future<void> saveTopicMasteries(
    String? userId,
    Map<String, TopicMastery> masteries,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _keyForUser(userId);
    if (masteries.isEmpty) {
      await prefs.remove(key);
      return;
    }
    final encoded = masteries.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(key, jsonEncode(encoded));
  }
}

/// [MasteryRemoteSink] backed by Supabase `topic_mastery` table.
class SupabaseMasteryRemoteSink implements MasteryRemoteSink {
  @override
  bool get isReady => SupabaseService.instance.isInitialized;

  @override
  Future<List<TopicMastery>> fetchTopicMasteries(String userId) async {
    final rows = await SupabaseService.instance.client
        .from('topic_mastery')
        .select()
        .eq('user_id', userId);
    return (rows as List)
        .map((r) => TopicMastery.fromSupabaseRow(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<void> upsertTopicMasteries(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    await SupabaseService.instance.client
        .from('topic_mastery')
        .upsert(rows, onConflict: 'user_id,subject,topic');
  }
}

/// App-level singleton wiring [MasteryTracker] to SharedPreferences,
/// NetworkService, and SupabaseService.
class MasteryService {
  MasteryService._();

  static final MasteryTracker tracker = MasteryTracker(
    storage: SharedPreferencesMasteryStorage(),
    remoteSink: SupabaseMasteryRemoteSink(),
    isOnline: NetworkService.isOnline,
    getCurrentUserId: () => SupabaseService.instance.currentUser?.id,
    onMasteryChanged: () => MasteryService.invalidateCache(),
    onTopicReviewed: (topic) => MasteryService.updateSingleTopic(topic),
  );

  static Map<String, TopicMastery>? _cachedMasteries;
  static DateTime? _masteriesCacheTime;
  static const Duration cacheTtl = Duration(seconds: 60);

  /// Invalidates the topic mastery cache and the recommendations cache.
  static void invalidateCache() {
    _cachedMasteries = null;
    _masteriesCacheTime = null;
    RecommendationEngine.invalidateCache();
  }

  /// Updates a single topic in the cache without invalidating recommendations ranking.
  static void updateSingleTopic(TopicMastery topic) {
    if (_cachedMasteries != null) {
      _cachedMasteries![topic.key] = topic;
      _masteriesCacheTime = DateTime.now();
    }
  }

  /// Updates the topic mastery cache immediately and persists to local storage.
  static Future<void> updateCache(Map<String, TopicMastery> masteries) async {
    _cachedMasteries = Map<String, TopicMastery>.from(masteries);
    _masteriesCacheTime = DateTime.now();
    await tracker.storage.saveTopicMasteries(
      SupabaseService.instance.currentUser?.id,
      masteries,
    );
    RecommendationEngine.invalidateCache();
  }

  /// Loads topic masteries, checking in-memory cache first (60s TTL), and rebuilding
  /// chronologically from `question_attempts` when `topic_mastery` is empty.
  ///
  /// Parallelizes the remote `topic_mastery` and `question_attempts` fetches
  /// with Future.wait where they do not depend on each other.
  static Future<Map<String, TopicMastery>> loadOrRebuildMasteries({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getKeys().isEmpty) {
      _cachedMasteries = null;
      _masteriesCacheTime = null;
      RecommendationEngine.invalidateCache();
    }

    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedMasteries != null &&
        _masteriesCacheTime != null &&
        now.difference(_masteriesCacheTime!) < cacheTtl) {
      return _cachedMasteries!;
    }

    final userId = SupabaseService.instance.currentUser?.id;

    // Parallelize local storage reads
    final localMasteriesFuture = tracker.storage.loadTopicMasteries(userId);
    final localAttemptsFuture = AttemptSyncService.logger.getAttempts(userId: userId);

    // Parallelize remote fetches if signed in and online
    final bool canFetchRemote = userId != null &&
        SupabaseService.instance.isInitialized &&
        await NetworkService.isOnline();

    Future<List<TopicMastery>> remoteMasteriesFuture = Future.value(const []);
    Future<List<QuestionAttempt>> remoteAttemptsFuture = Future.value(const []);

    if (canFetchRemote) {
      remoteMasteriesFuture = tracker.remoteSink
          .fetchTopicMasteries(userId)
          .timeout(const Duration(seconds: 3))
          .catchError((e) {
        debugPrint('Error fetching topic_mastery: $e');
        return <TopicMastery>[];
      });

      remoteAttemptsFuture = SupabaseService.instance.client
          .from('question_attempts')
          .select()
          .eq('user_id', userId)
          .order('answered_at', ascending: true)
          .timeout(const Duration(seconds: 3))
          .then((rows) => (rows as List)
              .map((r) => QuestionAttempt.fromJson(Map<String, dynamic>.from(r as Map)))
              .toList())
          .catchError((e) {
        debugPrint('Error fetching question_attempts for mastery rebuild: $e');
        return <QuestionAttempt>[];
      });
    }

    final results = await Future.wait([
      localMasteriesFuture,
      localAttemptsFuture,
      remoteMasteriesFuture,
      remoteAttemptsFuture,
    ]);

    final localMasteries = results[0] as Map<String, TopicMastery>;
    final localAttempts = results[1] as List<QuestionAttempt>;
    final remoteMasteries = results[2] as List<TopicMastery>;
    final remoteAttempts = results[3] as List<QuestionAttempt>;

    Map<String, TopicMastery> finalMasteries = {};

    if (remoteMasteries.isNotEmpty) {
      final merged = Map<String, TopicMastery>.from(localMasteries);
      for (final row in remoteMasteries) {
        final existing = merged[row.key];
        if (existing == null || row.updatedAt.isAfter(existing.updatedAt)) {
          merged[row.key] = row;
        }
      }
      await tracker.storage.saveTopicMasteries(userId, merged);
      finalMasteries = merged;
    } else {
      final attempts = localAttempts.isNotEmpty ? localAttempts : remoteAttempts;
      if (attempts.isNotEmpty && (localMasteries.isEmpty || canFetchRemote)) {
        finalMasteries = await tracker.rebuildFromAttempts(
          attempts,
          userId: userId,
          existingMasteries: localMasteries,
        );
      } else {
        finalMasteries = localMasteries;
      }
    }

    _cachedMasteries = finalMasteries;
    _masteriesCacheTime = DateTime.now();
    return finalMasteries;
  }
}
