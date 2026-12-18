import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/habit_cache.dart';
import '../core/services/home_widget_service.dart';
import '../core/services/reminder_service.dart';
import '../core/utils/date_utils.dart';
import '../data/models/habit.dart';
import '../data/models/habit_log.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/habit_repository.dart';
import 'streak_calculator.dart';

String friendlyErrorMessage(Object error) {
  if (error is AuthException) {
    final msg = error.message.trim();
    if (msg.toLowerCase().contains('invalid login credentials')) {
      return 'Email or password is incorrect. Double-check both and try again.';
    }
    if (msg.toLowerCase().contains('email not confirmed')) {
      return 'Check your inbox and confirm your email address before signing in.';
    }
    if (msg.isNotEmpty) return msg;
  }
  if (error is PostgrestException) {
    if (error.message.toLowerCase().contains('does not exist')) {
      return 'Database tables are missing. Run the Supabase SQL migration first.';
    }
    return error.message;
  }
  return 'Something went wrong. Check your connection and try again.';
}

class ThemeController extends ChangeNotifier {
  ThemeController({ThemeMode initialMode = ThemeMode.system, this.prefs})
      : _mode = initialMode;

  static const _storageKey = 'happits_theme_mode';

  final SharedPreferences? prefs;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  static Future<ThemeController> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      final mode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
      return ThemeController(initialMode: mode, prefs: prefs);
    } catch (_) {
      return ThemeController();
    }
  }

  void setMode(ThemeMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    prefs?.setString(_storageKey, mode.name);
    notifyListeners();
  }
}

class AuthController extends ChangeNotifier {
  AuthController(this._repo) : _user = _repo.currentUser {
    _sub = _repo.authStateChanges.listen((profile) {
      _user = profile;
      if (profile == null) _needsPasswordReset = false;
      notifyListeners();
    });
    _recoverySub = _repo.passwordRecoveryEvents.listen((needsReset) {
      if (needsReset) {
        _needsPasswordReset = true;
        _error = null;
        notifyListeners();
      }
    });
  }

  final AuthRepository _repo;
  StreamSubscription<UserProfile?>? _sub;
  StreamSubscription<bool>? _recoverySub;

  UserProfile? _user;
  bool _busy = false;
  bool _needsPasswordReset = false;
  String? _error;
  String? _infoMessage;

  UserProfile? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isBusy => _busy;
  bool get needsPasswordReset => _needsPasswordReset;
  String? get error => _error;
  String? get infoMessage => _infoMessage;

  void clearMessages() {
    if (_error == null && _infoMessage == null) return;
    _error = null;
    _infoMessage = null;
    notifyListeners();
  }

  void cancelPasswordRecovery() {
    if (!_needsPasswordReset) return;
    _needsPasswordReset = false;
    _error = null;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _busy = true;
    _error = null;
    _infoMessage = null;
    notifyListeners();

    try {
      _user = await _repo.signIn(email: email, password: password);
      return true;
    } catch (e) {
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _busy = true;
    _error = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final outcome = await _repo.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (outcome.requiresEmailVerification) {
        _infoMessage =
            'Account created. Check your inbox to verify your email, then sign in.';
      } else {
        _user = outcome.profile;
      }
      return true;
    } catch (e) {
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _busy = true;
    _error = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _repo.sendPasswordReset(email);
      _infoMessage = 'Password reset link sent to ${email.trim()}.';
      return true;
    } catch (e) {
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> updatePassword(String newPassword) async {
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      await _repo.updatePassword(newPassword);
      _needsPasswordReset = false;
      return true;
    } catch (e) {
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> updateDisplayName(String displayName) async {
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _repo.updateDisplayName(displayName);
      return true;
    } catch (e) {
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      await _repo.signOut();
      _user = null;
      _needsPasswordReset = false;
    } catch (e) {
      _error = friendlyErrorMessage(e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recoverySub?.cancel();
    super.dispose();
  }
}

enum TodayFilter { all, remaining, completed }

class HabitController extends ChangeNotifier {
  HabitController(
    this._repo, {
    ReminderService? reminders,
    HabitCache? cache,
    HomeWidgetService? homeWidget,
  })  : _reminders = reminders ?? const NoopReminderService(),
        _cache = cache ?? const NoopHabitCache(),
        _homeWidget = homeWidget ?? const NoopHomeWidgetService();

  final HabitRepository _repo;
  final ReminderService _reminders;
  final HabitCache _cache;
  final HomeWidgetService _homeWidget;

  List<Habit> _habits = const [];
  List<HabitLog> _logs = const [];
  DateTime _selectedDate = HappitsDateUtils.today();
  TodayFilter _filter = TodayFilter.all;
  bool _loading = false;
  bool _loadedOnce = false;
  bool _isOffline = false;
  String? _activeUserId;
  String? _error;

  List<Habit> get allHabits => _habits;
  List<Habit> get activeHabits =>
      _habits.where((h) => !h.isArchived).toList(growable: false);
  List<Habit> get archivedHabits =>
      _habits.where((h) => h.isArchived).toList(growable: false);
  List<HabitLog> get logs => _logs;
  DateTime get selectedDate => _selectedDate;
  TodayFilter get filter => _filter;
  bool get isLoading => _loading;
  bool get hasLoaded => _loadedOnce;
  bool get isOffline => _isOffline;
  String? get error => _error;
  ReminderService get reminders => _reminders;
  HomeWidgetService get homeWidget => _homeWidget;

  void selectDate(DateTime date) {
    final normalized = HappitsDateUtils.dateOnly(date);
    if (HappitsDateUtils.isSameDay(normalized, _selectedDate)) return;
    _selectedDate = normalized;
    notifyListeners();
  }

  void setFilter(TodayFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void clear({String? userId}) {
    final uid = userId ?? _activeUserId;
    _habits = const [];
    _logs = const [];
    _loadedOnce = false;
    _isOffline = false;
    _error = null;
    _activeUserId = null;
    if (uid != null && uid.isNotEmpty) {
      unawaited(_cache.clear(uid));
    }
    unawaited(_reminders.cancelAll());
    unawaited(_homeWidget.clearSummary());
    notifyListeners();
  }

  Future<void> loadAll({String? userId}) async {
    final uid = userId ?? _activeUserId;
    if (uid != null && uid.isNotEmpty) {
      _activeUserId = uid;
    }

    _loading = true;
    _error = null;

    // Hydrate immediately from local cache for instant startup & offline resilience.
    if (!_loadedOnce && _activeUserId != null) {
      final cached = await _cache.load(_activeUserId!);
      if (cached != null) {
        _habits = cached.habits;
        _logs = cached.logs;
        _loadedOnce = true;
        unawaited(_pushHomeWidgetUpdate());
      }
    }
    notifyListeners();

    try {
      final since = HappitsDateUtils.today().subtract(const Duration(days: 120));
      final results = await Future.wait([
        _repo.fetchHabits(),
        _repo.fetchLogsSince(since),
      ]);
      _habits = results[0] as List<Habit>;
      _logs = results[1] as List<HabitLog>;
      _loadedOnce = true;
      _isOffline = false;

      if (_activeUserId != null) {
        unawaited(
          _cache.save(userId: _activeUserId!, habits: _habits, logs: _logs),
        );
      }
      unawaited(_pushHomeWidgetUpdate());

      for (final habit in _habits) {
        if (habit.reminderTime != null) {
          unawaited(_reminders.syncReminder(habit));
        }
      }
    } catch (e) {
      if (_loadedOnce) {
        _isOffline = true;
        _error = null;
      } else {
        _error = friendlyErrorMessage(e);
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  List<Habit> scheduledHabitsFor(DateTime date) =>
      activeHabits.where((h) => h.isScheduledFor(date)).toList(growable: false);

  List<Habit> get filteredSelectedHabits {
    final scheduled = scheduledHabitsFor(_selectedDate);
    switch (_filter) {
      case TodayFilter.all:
        return scheduled;
      case TodayFilter.remaining:
        return scheduled
            .where((h) => !isCompletedOn(h, _selectedDate))
            .toList(growable: false);
      case TodayFilter.completed:
        return scheduled
            .where((h) => isCompletedOn(h, _selectedDate))
            .toList(growable: false);
    }
  }

  int countFor(String habitId, DateTime date) {
    final key = HappitsDateUtils.toIsoDate(date);
    for (final log in _logs) {
      if (log.habitId == habitId && log.dateKey == key) return log.count;
    }
    return 0;
  }

  bool isCompletedOn(Habit habit, DateTime date) =>
      countFor(habit.id, date) >= habit.targetCount;

  double completionRatioForDate(DateTime date) {
    final scheduled = scheduledHabitsFor(date);
    if (scheduled.isEmpty) return 0;
    final done = scheduled.where((h) => isCompletedOn(h, date)).length;
    return done / scheduled.length;
  }

  int completedCountForDate(DateTime date) =>
      scheduledHabitsFor(date).where((h) => isCompletedOn(h, date)).length;

  HabitStats statsFor(Habit habit) =>
      StreakCalculator.computeForHabit(habit, _logs);

  int get bestCurrentStreak {
    var best = 0;
    for (final habit in activeHabits) {
      final s = statsFor(habit).currentStreak;
      if (s > best) best = s;
    }
    return best;
  }

  Future<String?> stepHabit(
    Habit habit, {
    required String userId,
    DateTime? date,
  }) async {
    _activeUserId = userId;
    final targetDate = HappitsDateUtils.dateOnly(date ?? _selectedDate);
    final current = countFor(habit.id, targetDate);
    final next = current >= habit.targetCount ? 0 : current + 1;
    return _applyLogChange(
      habitId: habit.id,
      userId: userId,
      date: targetDate,
      nextCount: next,
    );
  }

  Future<String?> _applyLogChange({
    required String habitId,
    required String userId,
    required DateTime date,
    required int nextCount,
  }) async {
    final previousLogs = List<HabitLog>.from(_logs);
    final key = HappitsDateUtils.toIsoDate(date);
    final updated = List<HabitLog>.from(_logs)
      ..removeWhere((l) => l.habitId == habitId && l.dateKey == key);

    if (nextCount > 0) {
      updated.add(
        HabitLog(
          id: 'optimistic-$habitId-$key',
          habitId: habitId,
          userId: userId,
          completedOn: date,
          count: nextCount,
        ),
      );
    }

    _logs = updated;
    notifyListeners();

    try {
      final saved = await _repo.setLogCount(
        habitId: habitId,
        userId: userId,
        date: date,
        count: nextCount,
      );
      _logs = List<HabitLog>.from(_logs)
        ..removeWhere((l) => l.habitId == habitId && l.dateKey == key);
      if (saved != null) {
        _logs.add(saved);
      }
      _isOffline = false;
      unawaited(_persistAndPushWidget());
      notifyListeners();
      return null;
    } catch (e) {
      _logs = previousLogs;
      notifyListeners();
      return friendlyErrorMessage(e);
    }
  }

  Future<String?> createHabit(HabitDraft draft, {required String userId}) async {
    _activeUserId = userId;
    try {
      final created = await _repo.createHabit(draft, userId: userId);
      _habits = [..._habits, created];
      await _reminders.syncReminder(created);
      unawaited(_persistAndPushWidget());
      notifyListeners();
      return null;
    } catch (e) {
      return friendlyErrorMessage(e);
    }
  }

  Future<String?> updateHabit(Habit habit) async {
    try {
      final saved = await _repo.updateHabit(habit);
      _habits = _habits.map((h) => h.id == saved.id ? saved : h).toList();
      await _reminders.syncReminder(saved);
      unawaited(_persistAndPushWidget());
      notifyListeners();
      return null;
    } catch (e) {
      return friendlyErrorMessage(e);
    }
  }

  Future<String?> toggleArchive(Habit habit) =>
      updateHabit(habit.copyWith(isArchived: !habit.isArchived));

  Future<String?> deleteHabit(String habitId) async {
    final previousHabits = List<Habit>.from(_habits);
    final previousLogs = List<HabitLog>.from(_logs);
    _habits = _habits.where((h) => h.id != habitId).toList();
    _logs = _logs.where((l) => l.habitId != habitId).toList();
    notifyListeners();

    try {
      await _repo.deleteHabit(habitId);
      await _reminders.cancelReminder(habitId);
      unawaited(_persistAndPushWidget());
      return null;
    } catch (e) {
      _habits = previousHabits;
      _logs = previousLogs;
      notifyListeners();
      return friendlyErrorMessage(e);
    }
  }

  Future<void> _persistAndPushWidget() async {
    if (_activeUserId != null) {
      await _cache.save(userId: _activeUserId!, habits: _habits, logs: _logs);
    }
    await _pushHomeWidgetUpdate();
  }

  Future<void> _pushHomeWidgetUpdate() async {
    final today = HappitsDateUtils.today();
    final scheduled = scheduledHabitsFor(today);
    final done = completedCountForDate(today);
    final remaining = scheduled
        .where((h) => !isCompletedOn(h, today))
        .map((h) => h.title)
        .take(3)
        .toList(growable: false);

    await _homeWidget.updateSummary(
      WidgetProgressPayload(
        completedCount: done,
        totalCount: scheduled.length,
        nextHabits: remaining,
        dateLabel: HappitsDateUtils.formatHeaderDate(today),
      ),
    );
  }
}
