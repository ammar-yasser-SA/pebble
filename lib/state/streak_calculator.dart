import '../core/utils/date_utils.dart';
import '../data/models/habit.dart';
import '../data/models/habit_log.dart';

class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.completionRate30d,
    required this.totalCompletions,
  });

  final int currentStreak;
  final int bestStreak;
  final double completionRate30d;
  final int totalCompletions;
}

/// Pure, schedule-aware streak & consistency calculations.
/// Respects custom target days so rest days do not break a streak.
class StreakCalculator {
  const StreakCalculator._();

  static HabitStats computeForHabit(
    Habit habit,
    List<HabitLog> logs, {
    DateTime? referenceDate,
  }) {
    final today = HappitsDateUtils.dateOnly(referenceDate ?? DateTime.now());
    final completedDates = <String>{};

    for (final log in logs) {
      if (log.habitId == habit.id && log.count >= habit.targetCount) {
        completedDates.add(log.dateKey);
      }
    }

    // Current streak: walk backwards from today (or yesterday if today isn't logged yet).
    var cursor = today;
    var currentStreak = 0;

    if (habit.isScheduledFor(cursor) &&
        !completedDates.contains(HappitsDateUtils.toIsoDate(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    for (var i = 0; i < 365; i++) {
      if (!habit.isScheduledFor(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      if (completedDates.contains(HappitsDateUtils.toIsoDate(cursor))) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // Best streak across all logged dates (up to 365 days back from today).
    var bestStreak = 0;
    var run = 0;
    final startWindow = today.subtract(const Duration(days: 364));
    for (var i = 0; i < 365; i++) {
      final d = startWindow.add(Duration(days: i));
      if (!habit.isScheduledFor(d)) continue;
      if (completedDates.contains(HappitsDateUtils.toIsoDate(d))) {
        run++;
        if (run > bestStreak) bestStreak = run;
      } else {
        run = 0;
      }
    }

    // 30-day scheduled completion rate
    var scheduled30 = 0;
    var done30 = 0;
    final habitStart = HappitsDateUtils.dateOnly(habit.createdAt);
    final thirtyDaysAgo = today.subtract(const Duration(days: 29));
    final effectiveStart =
        habitStart.isAfter(thirtyDaysAgo) ? habitStart : thirtyDaysAgo;

    for (var d = effectiveStart;
        !d.isAfter(today);
        d = d.add(const Duration(days: 1))) {
      if (!habit.isScheduledFor(d)) continue;
      scheduled30++;
      if (completedDates.contains(HappitsDateUtils.toIsoDate(d))) {
        done30++;
      }
    }

    final rate30 = scheduled30 == 0 ? 0.0 : done30 / scheduled30;

    return HabitStats(
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      completionRate30d: rate30,
      totalCompletions: completedDates.length,
    );
  }

  /// Computes per-day completion ratio (0.0..1.0) across active habits for heatmap cells.
  static Map<String, double> dailyCompletionRatios(
    List<Habit> activeHabits,
    List<HabitLog> logs, {
    required int days,
    DateTime? referenceDate,
  }) {
    final today = HappitsDateUtils.dateOnly(referenceDate ?? DateTime.now());
    final logIndex = <String, int>{};
    for (final log in logs) {
      logIndex['${log.habitId}|${log.dateKey}'] = log.count;
    }

    final ratios = <String, double>{};
    for (var i = days - 1; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      final dateKey = HappitsDateUtils.toIsoDate(date);
      var scheduled = 0;
      var completed = 0;
      for (final habit in activeHabits) {
        if (!habit.isScheduledFor(date)) continue;
        scheduled++;
        final count = logIndex['${habit.id}|$dateKey'] ?? 0;
        if (count >= habit.targetCount) completed++;
      }
      ratios[dateKey] = scheduled == 0 ? 0.0 : completed / scheduled;
    }
    return ratios;
  }
}
