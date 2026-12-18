import 'dart:async';

import '../../core/utils/date_utils.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../models/user_profile.dart';
import 'auth_repository.dart';
import 'habit_repository.dart';

/// In-memory repositories for 1-tap interactive phone demo without requiring sign-up.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({required this.onExitDemo});

  final VoidCallback onExitDemo;
  final _controller = StreamController<UserProfile?>.broadcast();
  UserProfile? _user = const UserProfile(
    id: 'demo-user',
    email: 'demo@happits.app',
    displayName: 'Guest',
  );

  @override
  UserProfile? get currentUser => _user;

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async =>
      _user!;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async =>
      SignUpOutcome(requiresEmailVerification: false, profile: _user);

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<UserProfile> updateDisplayName(String displayName) async {
    _user = _user!.copyWith(displayName: displayName.trim());
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
    onExitDemo();
  }

  void dispose() => _controller.close();
}

typedef VoidCallback = void Function();

class DemoHabitRepository implements HabitRepository {
  DemoHabitRepository() {
    _seed();
  }

  final List<Habit> _habits = [];
  final List<HabitLog> _logs = [];
  int _nextId = 10;

  void _seed() {
    final today = HappitsDateUtils.today();
    final created = today.subtract(const Duration(days: 84));

    _habits.addAll([
      Habit(
        id: 'demo-water',
        userId: 'demo-user',
        title: 'Drink water',
        description: 'Morning',
        iconKey: 'water',
        colorKey: 'forest',
        targetCount: 6,
        createdAt: created,
      ),
      Habit(
        id: 'demo-meditate',
        userId: 'demo-user',
        title: 'Meditate',
        description: 'Morning',
        iconKey: 'spa',
        colorKey: 'blossom',
        createdAt: created,
      ),
      Habit(
        id: 'demo-stretch',
        userId: 'demo-user',
        title: 'Stretch',
        description: 'Morning',
        iconKey: 'meditate',
        colorKey: 'apricot',
        createdAt: created,
      ),
      Habit(
        id: 'demo-walk',
        userId: 'demo-user',
        title: 'Take a walk',
        description: 'Afternoon',
        iconKey: 'walk',
        colorKey: 'sage',
        createdAt: created,
      ),
      Habit(
        id: 'demo-journal',
        userId: 'demo-user',
        title: 'Write in my journal',
        description: 'Evening',
        iconKey: 'journal',
        colorKey: 'berry',
        createdAt: created,
      ),
    ]);

    // Deterministic 12-week history so streaks & heatmap feel natural.
    for (var dayOffset = 83; dayOffset >= 1; dayOffset--) {
      final date = today.subtract(Duration(days: dayOffset));
      final iso = HappitsDateUtils.toIsoDate(date);

      for (var hIdx = 0; hIdx < _habits.length; hIdx++) {
        final habit = _habits[hIdx];
        if (!habit.isScheduledFor(date)) continue;

        // Recent 6 days keep strong active streaks on the first 3 habits.
        final keepRecent = dayOffset <= 6 && hIdx < 3;
        final hash = (dayOffset * 17 + hIdx * 31) % 10;
        final completed = keepRecent || hash >= 3;
        if (!completed) continue;

        _logs.add(
          HabitLog(
            id: 'demo-log-${habit.id}-$iso',
            habitId: habit.id,
            userId: 'demo-user',
            completedOn: date,
            count: habit.targetCount,
          ),
        );
      }
    }

    // Seed partial progress for today so the user sees both completed and active cards.
    final todayIso = HappitsDateUtils.toIsoDate(today);
    _logs.addAll([
      HabitLog(
        id: 'demo-log-meditate-$todayIso',
        habitId: 'demo-meditate',
        userId: 'demo-user',
        completedOn: today,
        count: 1,
      ),
      HabitLog(
        id: 'demo-log-stretch-$todayIso',
        habitId: 'demo-stretch',
        userId: 'demo-user',
        completedOn: today,
        count: 1,
      ),
    ]);
  }

  @override
  Future<List<Habit>> fetchHabits() async => List.of(_habits);

  @override
  Future<List<HabitLog>> fetchLogsSince(DateTime sinceDate) async =>
      List.of(_logs);

  @override
  Future<Habit> createHabit(HabitDraft draft, {required String userId}) async {
    final habit = Habit(
      id: 'demo-${_nextId++}',
      userId: userId,
      title: draft.title,
      description: draft.description,
      iconKey: draft.iconKey,
      colorKey: draft.colorKey,
      frequency: draft.frequency,
      targetDays: draft.targetDays,
      targetCount: draft.targetCount,
      reminderTime: draft.reminderTime,
      createdAt: DateTime.now(),
    );
    _habits.add(habit);
    return habit;
  }

  @override
  Future<Habit> updateHabit(Habit habit) async {
    final idx = _habits.indexWhere((h) => h.id == habit.id);
    if (idx >= 0) _habits[idx] = habit;
    return habit;
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    _habits.removeWhere((h) => h.id == habitId);
    _logs.removeWhere((l) => l.habitId == habitId);
  }

  @override
  Future<HabitLog?> setLogCount({
    required String habitId,
    required String userId,
    required DateTime date,
    required int count,
  }) async {
    final iso = HappitsDateUtils.toIsoDate(date);
    _logs.removeWhere((l) => l.habitId == habitId && l.dateKey == iso);
    if (count <= 0) return null;
    final log = HabitLog(
      id: 'demo-log-$habitId-$iso',
      habitId: habitId,
      userId: userId,
      completedOn: date,
      count: count,
    );
    _logs.add(log);
    return log;
  }
}
