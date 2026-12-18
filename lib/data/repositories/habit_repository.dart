import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/date_utils.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';

abstract class HabitRepository {
  Future<List<Habit>> fetchHabits();
  Future<List<HabitLog>> fetchLogsSince(DateTime sinceDate);
  Future<Habit> createHabit(HabitDraft draft, {required String userId});
  Future<List<Habit>> createHabitsBatch(
    List<HabitDraft> drafts, {
    required String userId,
  });
  Future<Habit> updateHabit(Habit habit);
  Future<void> deleteHabit(String habitId);
  Future<HabitLog?> setLogCount({
    required String habitId,
    required String userId,
    required DateTime date,
    required int count,
  });
}

class SupabaseHabitRepository implements HabitRepository {
  SupabaseHabitRepository(this._client);

  static const _timeout = Duration(seconds: 12);

  final SupabaseClient _client;

  @override
  Future<List<Habit>> fetchHabits() async {
    final rows = await _client
        .from('habits')
        .select()
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true)
        .timeout(_timeout);

    return (rows as List<dynamic>)
        .map((r) => Habit.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<List<HabitLog>> fetchLogsSince(DateTime sinceDate) async {
    final iso = HappitsDateUtils.toIsoDate(sinceDate);
    final rows = await _client
        .from('habit_logs')
        .select()
        .gte('completed_on', iso)
        .order('completed_on', ascending: false)
        .timeout(_timeout);

    return (rows as List<dynamic>)
        .map((r) => HabitLog.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Map<String, dynamic> _draftToInsertRow(HabitDraft draft, String userId) => {
        'user_id': userId,
        'title': draft.title.trim(),
        'description': draft.description.trim(),
        'icon_key': draft.iconKey,
        'color_key': draft.colorKey,
        'frequency_type': draft.frequency.value,
        'target_days': draft.targetDays,
        'target_count': draft.targetCount,
        'reminder_time': draft.reminderTime,
      };

  @override
  Future<Habit> createHabit(HabitDraft draft, {required String userId}) async {
    final row = await _client
        .from('habits')
        .insert(_draftToInsertRow(draft, userId))
        .select()
        .single()
        .timeout(_timeout);
    return Habit.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<List<Habit>> createHabitsBatch(
    List<HabitDraft> drafts, {
    required String userId,
  }) async {
    if (drafts.isEmpty) return const [];
    final rows = await _client
        .from('habits')
        .insert([for (final d in drafts) _draftToInsertRow(d, userId)])
        .select()
        .timeout(_timeout);
    return (rows as List<dynamic>)
        .map((r) => Habit.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<Habit> updateHabit(Habit habit) async {
    final row = await _client
        .from('habits')
        .update(habit.toUpdateJson())
        .eq('id', habit.id)
        .select()
        .single()
        .timeout(_timeout);
    return Habit.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    await _client.from('habits').delete().eq('id', habitId).timeout(_timeout);
  }

  @override
  Future<HabitLog?> setLogCount({
    required String habitId,
    required String userId,
    required DateTime date,
    required int count,
  }) async {
    final isoDate = HappitsDateUtils.toIsoDate(date);
    if (count <= 0) {
      await _client
          .from('habit_logs')
          .delete()
          .eq('habit_id', habitId)
          .eq('completed_on', isoDate)
          .timeout(_timeout);
      return null;
    }

    final row = await _client
        .from('habit_logs')
        .upsert(
          {
            'habit_id': habitId,
            'user_id': userId,
            'completed_on': isoDate,
            'count': count,
          },
          onConflict: 'habit_id,completed_on',
        )
        .select()
        .single()
        .timeout(_timeout);

    return HabitLog.fromJson(Map<String, dynamic>.from(row));
  }
}
