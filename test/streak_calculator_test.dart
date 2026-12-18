import 'package:flutter_test/flutter_test.dart';
import 'package:happits/data/models/habit.dart';
import 'package:happits/data/models/habit_log.dart';
import 'package:happits/state/streak_calculator.dart';

void main() {
  group('StreakCalculator', () {
    test('counts consecutive daily completions and allows pending today', () {
      final today = DateTime(2026, 12, 18); // Friday
      final habit = Habit(
        id: 'h1',
        userId: 'u1',
        title: 'Read 20 min',
        createdAt: DateTime(2026, 12, 1),
      );

      final logs = [
        HabitLog(
          id: 'l1',
          habitId: 'h1',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 17),
        ),
        HabitLog(
          id: 'l2',
          habitId: 'h1',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 16),
        ),
        HabitLog(
          id: 'l3',
          habitId: 'h1',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 15),
        ),
      ];

      final stats = StreakCalculator.computeForHabit(
        habit,
        logs,
        referenceDate: today,
      );

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
      expect(stats.totalCompletions, 3);
    });

    test('does not break weekday streak across weekend rest days', () {
      final monday = DateTime(2026, 12, 14); // Monday
      final habit = Habit(
        id: 'h2',
        userId: 'u1',
        title: 'Deep work',
        frequency: HabitFrequency.weekdays,
        targetDays: const [1, 2, 3, 4, 5],
        createdAt: DateTime(2026, 12, 1),
      );

      final logs = [
        HabitLog(
          id: 'l1',
          habitId: 'h2',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 14), // Mon
        ),
        HabitLog(
          id: 'l2',
          habitId: 'h2',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 11), // Fri
        ),
        HabitLog(
          id: 'l3',
          habitId: 'h2',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 10), // Thu
        ),
      ];

      final stats = StreakCalculator.computeForHabit(
        habit,
        logs,
        referenceDate: monday,
      );

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
    });

    test('requires full targetCount before counting a day complete', () {
      final today = DateTime(2026, 12, 18);
      final habit = Habit(
        id: 'h3',
        userId: 'u1',
        title: 'Drink water',
        targetCount: 4,
        createdAt: DateTime(2026, 12, 15),
      );

      final logs = [
        HabitLog(
          id: 'l1',
          habitId: 'h3',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 18),
          count: 3, // incomplete
        ),
        HabitLog(
          id: 'l2',
          habitId: 'h3',
          userId: 'u1',
          completedOn: DateTime(2026, 12, 17),
          count: 4, // complete
        ),
      ];

      final stats = StreakCalculator.computeForHabit(
        habit,
        logs,
        referenceDate: today,
      );

      expect(stats.currentStreak, 1);
      expect(stats.totalCompletions, 1);
    });
  });
}
