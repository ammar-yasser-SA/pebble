import 'package:flutter_test/flutter_test.dart';
import 'package:happits/core/services/reminder_service.dart';
import 'package:happits/core/utils/date_utils.dart';
import 'package:happits/data/models/habit.dart';
import 'package:happits/data/models/habit_log.dart';
import 'package:happits/data/repositories/habit_repository.dart';
import 'package:happits/state/app_controllers.dart';

class _SpyReminderService implements ReminderService {
  final List<String> syncedIds = [];
  final List<String> cancelledIds = [];
  bool clearedAll = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissionIfNeeded() async => true;

  @override
  Future<void> syncReminder(Habit habit) async {
    syncedIds.add('${habit.id}:${habit.reminderTime ?? 'off'}');
  }

  @override
  Future<void> cancelReminder(String habitId) async {
    cancelledIds.add(habitId);
  }

  @override
  Future<void> cancelAll() async {
    clearedAll = true;
  }
}

class _ControllableHabitRepository implements HabitRepository {
  bool failNextWrite = false;
  final List<Habit> habits = [];
  final List<HabitLog> logs = [];
  int _seq = 1;

  @override
  Future<List<Habit>> fetchHabits() async => List.of(habits);

  @override
  Future<List<HabitLog>> fetchLogsSince(DateTime sinceDate) async =>
      List.of(logs);

  @override
  Future<Habit> createHabit(HabitDraft draft, {required String userId}) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw Exception('Simulated network outage');
    }
    final habit = Habit(
      id: 'h-${_seq++}',
      userId: userId,
      title: draft.title,
      description: draft.description,
      iconKey: draft.iconKey,
      colorKey: draft.colorKey,
      frequency: draft.frequency,
      targetDays: draft.targetDays,
      targetCount: draft.targetCount,
      reminderTime: draft.reminderTime,
      createdAt: DateTime(2026, 12, 1),
    );
    habits.add(habit);
    return habit;
  }

  @override
  Future<Habit> updateHabit(Habit habit) async {
    final idx = habits.indexWhere((h) => h.id == habit.id);
    if (idx >= 0) habits[idx] = habit;
    return habit;
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw Exception('Delete failed');
    }
    habits.removeWhere((h) => h.id == habitId);
    logs.removeWhere((l) => l.habitId == habitId);
  }

  @override
  Future<HabitLog?> setLogCount({
    required String habitId,
    required String userId,
    required DateTime date,
    required int count,
  }) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw Exception('Sync error');
    }
    final iso = HappitsDateUtils.toIsoDate(date);
    logs.removeWhere((l) => l.habitId == habitId && l.dateKey == iso);
    if (count <= 0) return null;
    final saved = HabitLog(
      id: 'log-$habitId-$iso',
      habitId: habitId,
      userId: userId,
      completedOn: date,
      count: count,
    );
    logs.add(saved);
    return saved;
  }
}

void main() {
  group('HabitController optimistic updates & reminders', () {
    test('rolls back optimistic check-off when repository write fails', () async {
      final repo = _ControllableHabitRepository();
      final reminders = _SpyReminderService();
      final controller = HabitController(repo, reminders: reminders);
      addTearDown(controller.dispose);

      await controller.createHabit(
        const HabitDraft(title: 'Drink water', targetCount: 2),
        userId: 'u1',
      );
      final habit = controller.activeHabits.first;
      final today = HappitsDateUtils.today();

      // First step succeeds (0 -> 1)
      expect(await controller.stepHabit(habit, userId: 'u1', date: today), isNull);
      expect(controller.countFor(habit.id, today), 1);

      // Second step fails and rolls back cleanly to 1
      repo.failNextWrite = true;
      final err = await controller.stepHabit(habit, userId: 'u1', date: today);
      expect(err, isNotNull);
      expect(controller.countFor(habit.id, today), 1);
    });

    test('syncs and cancels reminders across create, edit, delete, and clear',
        () async {
      final repo = _ControllableHabitRepository();
      final reminders = _SpyReminderService();
      final controller = HabitController(repo, reminders: reminders);
      addTearDown(controller.dispose);

      await controller.createHabit(
        const HabitDraft(title: 'Read', reminderTime: '21:30'),
        userId: 'u1',
      );
      final habit = controller.activeHabits.first;
      expect(reminders.syncedIds, contains('${habit.id}:21:30'));

      await controller.deleteHabit(habit.id);
      expect(reminders.cancelledIds, contains(habit.id));

      controller.clear();
      expect(reminders.clearedAll, isTrue);
    });
  });

  group('LocalReminderService.parseHourMinute', () {
    test('parses valid 24-hour times and rejects invalid values', () {
      expect(LocalReminderService.parseHourMinute('00:00'), (0, 0));
      expect(LocalReminderService.parseHourMinute('08:30'), (8, 30));
      expect(LocalReminderService.parseHourMinute('23:59'), (23, 59));
      expect(LocalReminderService.parseHourMinute('24:00'), isNull);
      expect(LocalReminderService.parseHourMinute('12:60'), isNull);
      expect(LocalReminderService.parseHourMinute('invalid'), isNull);
    });
  });
}
