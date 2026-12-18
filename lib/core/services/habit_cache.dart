import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/habit.dart';
import '../../data/models/habit_log.dart';

class CachedHabitSnapshot {
  const CachedHabitSnapshot({
    required this.habits,
    required this.logs,
    required this.savedAt,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;
  final DateTime savedAt;
}

/// Per-user offline read cache so habits remain readable without network connectivity.
abstract class HabitCache {
  Future<CachedHabitSnapshot?> load(String userId);
  Future<void> save({
    required String userId,
    required List<Habit> habits,
    required List<HabitLog> logs,
  });
  Future<void> clear(String userId);
}

class NoopHabitCache implements HabitCache {
  const NoopHabitCache();

  @override
  Future<CachedHabitSnapshot?> load(String userId) async => null;

  @override
  Future<void> save({
    required String userId,
    required List<Habit> habits,
    required List<HabitLog> logs,
  }) async {}

  @override
  Future<void> clear(String userId) async {}
}

class PrefsHabitCache implements HabitCache {
  PrefsHabitCache({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  String _keyFor(String userId) => 'happits_cache_v1_$userId';

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<CachedHabitSnapshot?> load(String userId) async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_keyFor(userId));
      if (raw == null || raw.isEmpty) return null;

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final habits = (map['habits'] as List<dynamic>? ?? const [])
          .map((e) => Habit.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final logs = (map['logs'] as List<dynamic>? ?? const [])
          .map((e) => HabitLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final savedAt =
          DateTime.tryParse(map['saved_at'] as String? ?? '') ?? DateTime.now();

      return CachedHabitSnapshot(habits: habits, logs: logs, savedAt: savedAt);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save({
    required String userId,
    required List<Habit> habits,
    required List<HabitLog> logs,
  }) async {
    try {
      final prefs = await _getPrefs();
      final payload = jsonEncode({
        'saved_at': DateTime.now().toIso8601String(),
        'habits': habits
            .map(
              (h) => {
                'id': h.id,
                'user_id': h.userId,
                'title': h.title,
                'description': h.description,
                'icon_key': h.iconKey,
                'color_key': h.colorKey,
                'frequency_type': h.frequency.value,
                'target_days': h.targetDays,
                'target_count': h.targetCount,
                'reminder_time': h.reminderTime,
                'is_archived': h.isArchived,
                'sort_order': h.sortOrder,
                'created_at': h.createdAt.toIso8601String(),
              },
            )
            .toList(),
        'logs': logs
            .map(
              (l) => {
                'id': l.id,
                'habit_id': l.habitId,
                'user_id': l.userId,
                'completed_on': l.dateKey,
                'count': l.count,
                'note': l.note,
              },
            )
            .toList(),
      });
      await prefs.setString(_keyFor(userId), payload);
    } catch (_) {
      // Cache write failures must never block normal app usage.
    }
  }

  @override
  Future<void> clear(String userId) async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_keyFor(userId));
    } catch (_) {}
  }
}
