import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/connectivity_service.dart';
import '../core/services/habit_cache.dart';
import '../core/services/home_widget_service.dart';
import '../core/services/offline_sync_queue.dart';
import '../core/services/pin_vault.dart';
import '../core/services/reminder_service.dart';
import '../core/services/sound_effects_service.dart';
import '../core/utils/date_utils.dart';
import '../data/models/habit.dart';
import '../data/models/habit_log.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/habit_repository.dart';
import 'streak_calculator.dart';

bool isNetworkError(Object error) {
  if (error is SocketException ||
      error is HandshakeException ||
      error is TimeoutException ||
      error is AuthRetryableFetchException) {
    return true;
  }
  final msg = error.toString().toLowerCase();
  return msg.contains('socketexception') ||
      msg.contains('failed host lookup') ||
      msg.contains('clientexception') ||
      msg.contains('network is unreachable') ||
      msg.contains('connection refused') ||
      msg.contains('connection closed') ||
      msg.contains('no address associated with hostname') ||
      msg.contains('timed out');
}

/// Detects Postgres RLS / missing JWT errors (`42501`, `PGRST301`, expired token)
/// so local-PIN writes safely queue on-device instead of showing raw SQL errors.
bool isRlsOrAuthSessionError(Object error) {
  if (error is PostgrestException) {
    final code = error.code ?? '';
    if (code == '42501' || code == 'PGRST301' || code == 'PGRST302') {
      return true;
    }
    final msg = error.message.toLowerCase();
    if (msg.contains('row-level security') || msg.contains('jwt')) {
      return true;
    }
  }
  return false;
}

String friendlyErrorMessage(Object error) {
  if (isNetworkError(error)) {
    return 'No internet connection. Turn on Wi-Fi, or unlock your saved account with your 4-digit PIN.';
  }
  if (isRlsOrAuthSessionError(error)) {
    return 'Cloud session needs a quick re-link. Your habits stay saved locally on this device.';
  }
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
  AuthController(
    this._repo, {
    PinVault? pinVault,
    ConnectivityController? connectivity,
  })  : _pinVault = pinVault ?? MemoryPinVault(),
        _connectivity = connectivity,
        _user = _repo.currentUser {
    _sub = _repo.authStateChanges.listen((profile) {
      if (profile != null) {
        _user = profile;
        _isOfflineSession = false;
      } else if (!_isOfflineSession && !_isLocked) {
        _user = null;
        _needsPasswordReset = false;
      }
      notifyListeners();
    });
    _recoverySub = _repo.passwordRecoveryEvents.listen((needsReset) {
      if (needsReset) {
        _needsPasswordReset = true;
        _isLocked = false;
        _error = null;
        notifyListeners();
      }
    });
    unawaited(initialize());
  }

  final AuthRepository _repo;
  final PinVault _pinVault;
  final ConnectivityController? _connectivity;
  StreamSubscription<UserProfile?>? _sub;
  StreamSubscription<bool>? _recoverySub;

  UserProfile? _user;
  bool _busy = false;
  bool _needsPasswordReset = false;
  bool _isOfflineSession = false;
  bool _isLocked = false;
  bool _initialized = false;
  bool _preferLinkEmailOnLock = false;
  List<SavedPinRecord> _savedPinAccounts = const [];
  String? _error;
  String? _infoMessage;

  UserProfile? get user => _user;
  bool get isSignedIn => _user != null && !_isLocked;
  bool get isLocked => _isLocked;
  bool get isBusy => _busy;
  bool get needsPasswordReset => _needsPasswordReset;
  bool get isOfflineSession => _isOfflineSession;
  bool get hasLiveSupabaseSession =>
      _repo.currentUser != null &&
      !_isOfflineSession &&
      _user != null &&
      _repo.currentUser!.id == _user!.id;
  List<SavedPinRecord> get savedPinAccounts => _savedPinAccounts;
  bool get hasSavedPinAccounts => _savedPinAccounts.isNotEmpty;
  String? get error => _error;
  String? get infoMessage => _infoMessage;

  bool get currentUserHasLocalPin {
    final email = _user?.email.trim().toLowerCase();
    if (email == null || email.isEmpty) return false;
    return _savedPinAccounts.any((r) => r.email.toLowerCase() == email);
  }

  /// Loads this device's saved PIN accounts and locks the app on cold launch
  /// whenever the active account has a device-bound PIN.
  Future<void> initialize() async {
    if (_initialized) {
      await refreshSavedPinAccounts();
      return;
    }
    _initialized = true;
    _savedPinAccounts = await _pinVault.listSavedAccounts();
    if (_user != null && currentUserHasLocalPin && !_needsPasswordReset) {
      _isLocked = true;
    }
    notifyListeners();
  }

  Future<void> refreshSavedPinAccounts() async {
    _savedPinAccounts = await _pinVault.listSavedAccounts();
    notifyListeners();
  }

  /// Locks the app back to the 4-digit PIN screen without destroying this device's
  /// Supabase session, so unlocking with PIN works both online and offline.
  void lockApp({bool openLinkEmail = false}) {
    _isLocked = true;
    _preferLinkEmailOnLock = openLinkEmail;
    _error = null;
    _infoMessage = null;
    notifyListeners();
  }

  bool consumePreferLinkEmail() {
    final val = _preferLinkEmailOnLock;
    _preferLinkEmailOnLock = false;
    return val;
  }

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

  /// Links an existing email account to THIS device once and binds a local 4-digit PIN.
  /// Never imports a PIN from another device — PINs are strictly device-bound.
  Future<bool> signIn({
    required String email,
    required String password,
    String? devicePin,
  }) async {
    _busy = true;
    _error = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final profile = await _repo.signIn(email: email, password: password);
      _user = profile;
      _isOfflineSession = false;
      _isLocked = false;

      if (devicePin != null && PinCrypto.isValidPin(devicePin)) {
        final deviceSecret = await _pinVault.getDeviceSecret();
        final salt = PinCrypto.generateSalt();
        final hash = PinCrypto.hashPin(
          devicePin,
          salt,
          deviceSecret: deviceSecret,
        );
        await _pinVault.saveRecord(
          SavedPinRecord(
            userId: profile.id,
            email: profile.email,
            displayName: profile.displayName,
            pinSalt: salt,
            pinHash: hash,
            deviceBound: true,
          ),
        );
      }
      await refreshSavedPinAccounts();
      return true;
    } catch (e) {
      if (isNetworkError(e)) _connectivity?.markOfflineFromError();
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
    required String pin,
  }) async {
    _busy = true;
    _error = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final deviceSecret = await _pinVault.getDeviceSecret();
      final salt = PinCrypto.generateSalt();
      final hash = PinCrypto.hashPin(pin, salt, deviceSecret: deviceSecret);

      final outcome = await _repo.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );

      final normalizedEmail = email.trim();
      final uid = outcome.profile?.id ?? '';
      if (uid.isNotEmpty) {
        await _pinVault.saveRecord(
          SavedPinRecord(
            userId: uid,
            email: normalizedEmail,
            displayName: displayName.trim(),
            pinSalt: salt,
            pinHash: hash,
            deviceBound: true,
          ),
        );
        await refreshSavedPinAccounts();
      }

      if (outcome.requiresEmailVerification) {
        _infoMessage =
            'Account created. Verify your email, then link it once on this device to unlock with your 4-digit PIN.';
      } else {
        _user = outcome.profile;
        _isOfflineSession = false;
        _isLocked = false;
      }
      return true;
    } catch (e) {
      if (isNetworkError(e)) _connectivity?.markOfflineFromError();
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Unlocks a device-bound account on THIS phone using its 4-digit PIN.
  /// Works identically online (keeping live Supabase sync) and offline (cached habits).
  /// Never opens on another device because verification uses this device's private secret.
  Future<bool> unlockWithPin({
    required String email,
    required String pin,
  }) async {
    _busy = true;
    _error = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final record = await _pinVault.findByEmail(email);
      if (record == null || record.userId.isEmpty) {
        _error =
            'This account is not registered on this device. Link your email once to enable PIN login here.';
        return false;
      }

      final deviceSecret = await _pinVault.getDeviceSecret();
      var valid = PinCrypto.verifyPin(
        pin: pin,
        salt: record.pinSalt,
        expectedHash: record.pinHash,
        deviceSecret: record.deviceBound ? deviceSecret : '',
      );

      // Transparently upgrade any legacy pre-device-bound PIN on this same device.
      if (valid && !record.deviceBound) {
        final newSalt = PinCrypto.generateSalt();
        final newHash =
            PinCrypto.hashPin(pin, newSalt, deviceSecret: deviceSecret);
        await _pinVault.saveRecord(
          SavedPinRecord(
            userId: record.userId,
            email: record.email,
            displayName: record.displayName,
            pinSalt: newSalt,
            pinHash: newHash,
            deviceBound: true,
          ),
        );
        await refreshSavedPinAccounts();
      }

      if (!valid) {
        _error = 'Incorrect 4-digit PIN for this device.';
        return false;
      }

      final liveUser = _repo.currentUser;
      if (liveUser != null && liveUser.id == record.userId) {
        _user = liveUser;
        _isOfflineSession = false;
      } else {
        _user = record.toUserProfile();
        _isOfflineSession = true;
      }
      _isLocked = false;
      return true;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Creates or updates this device's local 4-digit PIN for the signed-in account.
  Future<bool> setOfflinePin(String pin) async {
    final current = _user;
    if (current == null) return false;
    if (!PinCrypto.isValidPin(pin)) {
      _error = 'Enter a 4-digit numeric PIN.';
      notifyListeners();
      return false;
    }

    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final deviceSecret = await _pinVault.getDeviceSecret();
      final salt = PinCrypto.generateSalt();
      final hash = PinCrypto.hashPin(pin, salt, deviceSecret: deviceSecret);

      await _pinVault.saveRecord(
        SavedPinRecord(
          userId: current.id,
          email: current.email,
          displayName: current.displayName,
          pinSalt: salt,
          pinHash: hash,
          deviceBound: true,
        ),
      );
      await refreshSavedPinAccounts();
      return true;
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
      if (isNetworkError(e)) _connectivity?.markOfflineFromError();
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
      if (isNetworkError(e)) _connectivity?.markOfflineFromError();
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
      final existingPin = await _pinVault.findByEmail(_user!.email);
      if (existingPin != null) {
        await _pinVault.saveRecord(
          SavedPinRecord(
            userId: existingPin.userId,
            email: existingPin.email,
            displayName: _user!.displayName,
            pinSalt: existingPin.pinSalt,
            pinHash: existingPin.pinHash,
          ),
        );
        await refreshSavedPinAccounts();
      }
      return true;
    } catch (e) {
      if (isNetworkError(e)) _connectivity?.markOfflineFromError();
      _error = friendlyErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut({bool removeDevicePin = false}) async {
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      final email = _user?.email;
      if (removeDevicePin && email != null && email.isNotEmpty) {
        await _pinVault.removeByEmail(email);
        await refreshSavedPinAccounts();
      }
      try {
        await _repo.signOut();
      } catch (_) {
        // Allow signing out locally even when offline.
      }
      _user = null;
      _isLocked = false;
      _isOfflineSession = false;
      _needsPasswordReset = false;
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
    OfflineSyncQueue? syncQueue,
    ConnectivityController? connectivity,
    bool Function()? hasLiveAuthSession,
    SoundEffectsController? soundEffects,
  })  : _reminders = reminders ?? const NoopReminderService(),
        _cache = cache ?? const NoopHabitCache(),
        _homeWidget = homeWidget ?? const NoopHomeWidgetService(),
        _syncQueue = syncQueue ?? MemoryOfflineSyncQueue(),
        _connectivity = connectivity,
        _hasLiveAuthSession = hasLiveAuthSession,
        _soundEffects = soundEffects;

  final HabitRepository _repo;
  final ReminderService _reminders;
  final HabitCache _cache;
  final HomeWidgetService _homeWidget;
  final OfflineSyncQueue _syncQueue;
  final ConnectivityController? _connectivity;
  final bool Function()? _hasLiveAuthSession;
  final SoundEffectsController? _soundEffects;

  /// True when either the device is offline OR the user unlocked locally with
  /// their device PIN without an active Supabase JWT (so writes must queue locally
  /// rather than hitting Supabase RLS).
  bool get _shouldQueueLocally =>
      (_connectivity != null && !_connectivity.isOnline) ||
      (_hasLiveAuthSession != null && !_hasLiveAuthSession());

  List<Habit> _habits = const [];
  List<HabitLog> _logs = const [];
  DateTime _selectedDate = HappitsDateUtils.today();
  TodayFilter _filter = TodayFilter.all;
  bool _loading = false;
  bool _loadedOnce = false;
  bool _isOffline = false;
  bool _syncing = false;
  int _pendingSyncCount = 0;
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
  bool get isSyncing => _syncing;
  int get pendingSyncCount => _pendingSyncCount;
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

  /// Resets in-memory state when locking/signing out.
  /// Keeps local cache & pending queue intact when [preserveOfflineData] is true so offline PIN unlock can resume.
  void clear({String? userId, bool preserveOfflineData = false}) {
    final uid = userId ?? _activeUserId;
    _habits = const [];
    _logs = const [];
    _loadedOnce = false;
    _isOffline = false;
    _pendingSyncCount = 0;
    _error = null;
    _activeUserId = null;
    _connectivity?.setPendingCount(0);
    if (!preserveOfflineData && uid != null && uid.isNotEmpty) {
      unawaited(_cache.clear(uid));
      unawaited(_syncQueue.clear(uid));
    }
    unawaited(_reminders.cancelAll());
    unawaited(_homeWidget.clearSummary());
    notifyListeners();
  }

  Future<void> _refreshPendingCount() async {
    final uid = _activeUserId;
    if (uid == null) {
      _pendingSyncCount = 0;
    } else {
      _pendingSyncCount = (await _syncQueue.load(uid)).length;
    }
    _connectivity?.setPendingCount(_pendingSyncCount);
  }

  Future<void> loadAll({String? userId}) async {
    final uid = userId ?? _activeUserId;
    if (uid != null && uid.isNotEmpty) {
      _activeUserId = uid;
    }

    _loading = true;
    _error = null;

    if (!_loadedOnce && _activeUserId != null) {
      final cached = await _cache.load(_activeUserId!);
      if (cached != null) {
        _habits = cached.habits;
        _logs = cached.logs;
        _loadedOnce = true;
        unawaited(_pushHomeWidgetUpdate());
      }
      await _refreshPendingCount();
    }
    notifyListeners();

    if (_shouldQueueLocally) {
      _isOffline = true;
      _loadedOnce = true;
      _loading = false;
      notifyListeners();
      return;
    }

    try {
      // Flush any offline edits before fetching latest remote snapshot.
      if (_pendingSyncCount > 0) {
        await syncPendingChanges(refreshAfter: false);
      }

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
      if (isNetworkError(e)) {
        _connectivity?.markOfflineFromError();
        _isOffline = true;
        _loadedOnce = true;
        _error = null;
      } else if (_loadedOnce) {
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

  /// Replays every queued offline mutation to Supabase once Wi-Fi returns.
  /// Returns the number of synced operations.
  Future<int> syncPendingChanges({bool refreshAfter = true}) async {
    final uid = _activeUserId;
    if (uid == null || _syncing || _shouldQueueLocally) return 0;
    final ops = await _syncQueue.load(uid);
    if (ops.isEmpty) {
      _isOffline = false;
      if (refreshAfter) await loadAll(userId: uid);
      return 0;
    }

    _syncing = true;
    notifyListeners();

    final remaining = <PendingSyncOp>[];
    final idRemap = <String, String>{};
    var syncedCount = 0;

    for (var i = 0; i < ops.length; i++) {
      final op = ops[i];
      try {
        switch (op.type) {
          case SyncOpType.createHabit:
            final localId = op.payload['local_id'] as String? ?? '';
            final draft = HabitDraft(
              title: op.payload['title'] as String? ?? '',
              description: op.payload['description'] as String? ?? '',
              iconKey: op.payload['icon_key'] as String? ?? 'spa',
              colorKey: op.payload['color_key'] as String? ?? 'sage',
              frequency: HabitFrequency.fromValue(
                op.payload['frequency_type'] as String?,
              ),
              targetDays: (op.payload['target_days'] as List<dynamic>? ??
                      const [1, 2, 3, 4, 5, 6, 7])
                  .map((e) => (e as num).toInt())
                  .toList(),
              targetCount: (op.payload['target_count'] as num?)?.toInt() ?? 1,
              reminderTime: op.payload['reminder_time'] as String?,
            );
            final created = await _repo.createHabit(draft, userId: uid);
            if (localId.isNotEmpty) {
              idRemap[localId] = created.id;
            }
            syncedCount++;
          case SyncOpType.updateHabit:
            final rawId = op.payload['id'] as String? ?? '';
            final resolvedId = idRemap[rawId] ?? rawId;
            final habit = Habit.fromJson({
              ...op.payload,
              'id': resolvedId,
              'user_id': uid,
            });
            await _repo.updateHabit(habit);
            syncedCount++;
          case SyncOpType.deleteHabit:
            final rawId = op.payload['habit_id'] as String? ?? '';
            final resolvedId = idRemap[rawId] ?? rawId;
            if (!resolvedId.startsWith('local-')) {
              await _repo.deleteHabit(resolvedId);
            }
            syncedCount++;
          case SyncOpType.setLogCount:
            final rawId = op.payload['habit_id'] as String? ?? '';
            final resolvedId = idRemap[rawId] ?? rawId;
            final date = HappitsDateUtils.parseIsoDate(
              op.payload['completed_on'] as String,
            );
            final count = (op.payload['count'] as num?)?.toInt() ?? 0;
            await _repo.setLogCount(
              habitId: resolvedId,
              userId: uid,
              date: date,
              count: count,
            );
            syncedCount++;
        }
      } catch (e) {
        if (isNetworkError(e)) {
          _connectivity?.markOfflineFromError();
          // Preserve this op and all subsequent ops for the next reconnect.
          remaining.addAll(ops.sublist(i));
          break;
        }
        // Non-network error (e.g., auth session expired): preserve op so user data is never lost.
        remaining.addAll(ops.sublist(i));
        break;
      }
    }

    await _syncQueue.replaceAll(uid, remaining);
    await _refreshPendingCount();
    _syncing = false;

    if (remaining.isEmpty) {
      _isOffline = false;
      if (refreshAfter) {
        await loadAll(userId: uid);
      }
    } else {
      notifyListeners();
    }
    return syncedCount;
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
    if (nextCount > 0) {
      final scheduled = scheduledHabitsFor(date);
      final allDoneNow =
          scheduled.isNotEmpty && completedCountForDate(date) == scheduled.length;
      _soundEffects?.play(
        allDoneNow ? PebbleSound.complete : PebbleSound.check,
      );
    }
    notifyListeners();

    final offlineNow = _shouldQueueLocally || habitId.startsWith('local-');
    if (offlineNow) {
      await _queueLogOffline(
        userId: userId,
        habitId: habitId,
        dateKey: key,
        count: nextCount,
      );
      return null;
    }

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
      if (isNetworkError(e) || isRlsOrAuthSessionError(e)) {
        if (isNetworkError(e)) _connectivity?.markOfflineFromError();
        await _queueLogOffline(
          userId: userId,
          habitId: habitId,
          dateKey: key,
          count: nextCount,
        );
        return null;
      }
      _logs = previousLogs;
      notifyListeners();
      return friendlyErrorMessage(e);
    }
  }

  Future<void> _queueLogOffline({
    required String userId,
    required String habitId,
    required String dateKey,
    required int count,
  }) async {
    _isOffline = true;
    await _syncQueue.enqueue(
      userId,
      PendingSyncOp(
        id: 'op-log-${DateTime.now().microsecondsSinceEpoch}',
        type: SyncOpType.setLogCount,
        payload: {
          'habit_id': habitId,
          'completed_on': dateKey,
          'count': count,
        },
      ),
    );
    await _refreshPendingCount();
    await _persistAndPushWidget();
    notifyListeners();
  }

  /// Instant optimistic batch habit creation (0 ms perceived latency for onboarding):
  /// renders all selected habits immediately on Today, then pushes a single batch
  /// insert to Supabase in the background (or queues offline if no live cloud session).
  Future<void> createHabitsBatchOptimistic(
    List<HabitDraft> drafts, {
    required String userId,
  }) async {
    if (drafts.isEmpty) return;
    _activeUserId = userId;

    final now = DateTime.now();
    final baseMicros = now.microsecondsSinceEpoch;
    final locals = <Habit>[
      for (var i = 0; i < drafts.length; i++)
        Habit(
          id: 'local-${baseMicros + i}',
          userId: userId,
          title: drafts[i].title.trim(),
          description: drafts[i].description.trim(),
          iconKey: drafts[i].iconKey,
          colorKey: drafts[i].colorKey,
          frequency: drafts[i].frequency,
          targetDays: drafts[i].targetDays,
          targetCount: drafts[i].targetCount,
          reminderTime: drafts[i].reminderTime,
          createdAt: now,
        ),
    ];

    // 1. Update UI immediately in 1 frame (0 ms wait).
    _habits = [..._habits, ...locals];
    _loadedOnce = true;
    _soundEffects?.play(PebbleSound.add);
    notifyListeners();

    // Persist cache + widget + any reminders without blocking UI transition.
    unawaited(_persistAndPushWidget());
    for (final h in locals) {
      if (h.reminderTime != null) {
        unawaited(_reminders.syncReminder(h));
      }
    }

    Future<void> queueAllLocally() async {
      _isOffline = true;
      for (final localHabit in locals) {
        await _syncQueue.enqueue(
          userId,
          PendingSyncOp(
            id: 'op-create-${localHabit.id}',
            type: SyncOpType.createHabit,
            payload: {
              'local_id': localHabit.id,
              'title': localHabit.title,
              'description': localHabit.description,
              'icon_key': localHabit.iconKey,
              'color_key': localHabit.colorKey,
              'frequency_type': localHabit.frequency.value,
              'target_days': localHabit.targetDays,
              'target_count': localHabit.targetCount,
              'reminder_time': localHabit.reminderTime,
            },
          ),
        );
      }
      await _refreshPendingCount();
      await _persistAndPushWidget();
      notifyListeners();
    }

    if (_shouldQueueLocally) {
      unawaited(queueAllLocally());
      return;
    }

    // 2. Single multi-row batch insert in background; seamlessly remap local IDs -> server UUIDs.
    unawaited(() async {
      try {
        final created =
            await _repo.createHabitsBatch(drafts, userId: userId);
        if (created.length == locals.length) {
          final idMap = <String, Habit>{
            for (var i = 0; i < locals.length; i++) locals[i].id: created[i],
          };
          _habits = _habits.map((h) => idMap[h.id] ?? h).toList();
          // Also remap any check-offs the user tapped before the batch response returned.
          _logs = _logs.map((l) {
            final server = idMap[l.habitId];
            if (server == null) return l;
            return HabitLog(
              id: l.id,
              habitId: server.id,
              userId: l.userId,
              completedOn: l.completedOn,
              count: l.count,
            );
          }).toList();
          await _persistAndPushWidget();
          notifyListeners();
        }
      } catch (e) {
        if (isNetworkError(e)) _connectivity?.markOfflineFromError();
        await queueAllLocally();
      }
    }());
  }

  Future<String?> createHabit(HabitDraft draft, {required String userId}) async {
    _activeUserId = userId;

    if (_shouldQueueLocally) {
      await _createHabitOffline(draft, userId: userId);
      return null;
    }

    try {
      final created = await _repo.createHabit(draft, userId: userId);
      _habits = [..._habits, created];
      _soundEffects?.play(PebbleSound.add);
      unawaited(_reminders.syncReminder(created));
      unawaited(_persistAndPushWidget());
      notifyListeners();
      return null;
    } catch (e) {
      if (isNetworkError(e) || isRlsOrAuthSessionError(e)) {
        if (isNetworkError(e)) _connectivity?.markOfflineFromError();
        await _createHabitOffline(draft, userId: userId);
        return null;
      }
      return friendlyErrorMessage(e);
    }
  }

  Future<void> _createHabitOffline(
    HabitDraft draft, {
    required String userId,
  }) async {
    _isOffline = true;
    final localId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    final localHabit = Habit(
      id: localId,
      userId: userId,
      title: draft.title.trim(),
      description: draft.description.trim(),
      iconKey: draft.iconKey,
      colorKey: draft.colorKey,
      frequency: draft.frequency,
      targetDays: draft.targetDays,
      targetCount: draft.targetCount,
      reminderTime: draft.reminderTime,
      createdAt: DateTime.now(),
    );
    _habits = [..._habits, localHabit];
    _soundEffects?.play(PebbleSound.add);
    unawaited(_reminders.syncReminder(localHabit));
    await _syncQueue.enqueue(
      userId,
      PendingSyncOp(
        id: 'op-create-$localId',
        type: SyncOpType.createHabit,
        payload: {
          'local_id': localId,
          'title': localHabit.title,
          'description': localHabit.description,
          'icon_key': localHabit.iconKey,
          'color_key': localHabit.colorKey,
          'frequency_type': localHabit.frequency.value,
          'target_days': localHabit.targetDays,
          'target_count': localHabit.targetCount,
          'reminder_time': localHabit.reminderTime,
        },
      ),
    );
    await _refreshPendingCount();
    await _persistAndPushWidget();
    notifyListeners();
  }

  Future<String?> updateHabit(Habit habit) async {
    final uid = _activeUserId ?? habit.userId;
    final offlineNow = _shouldQueueLocally || habit.id.startsWith('local-');
    if (offlineNow) {
      await _updateHabitOffline(habit, userId: uid);
      return null;
    }

    try {
      final saved = await _repo.updateHabit(habit);
      _habits = _habits.map((h) => h.id == saved.id ? saved : h).toList();
      await _reminders.syncReminder(saved);
      unawaited(_persistAndPushWidget());
      notifyListeners();
      return null;
    } catch (e) {
      if (isNetworkError(e) || isRlsOrAuthSessionError(e)) {
        if (isNetworkError(e)) _connectivity?.markOfflineFromError();
        await _updateHabitOffline(habit, userId: uid);
        return null;
      }
      return friendlyErrorMessage(e);
    }
  }

  Future<void> _updateHabitOffline(Habit habit, {required String userId}) async {
    _isOffline = true;
    _habits = _habits.map((h) => h.id == habit.id ? habit : h).toList();
    await _reminders.syncReminder(habit);
    await _syncQueue.enqueue(
      userId,
      PendingSyncOp(
        id: 'op-update-${DateTime.now().microsecondsSinceEpoch}',
        type: SyncOpType.updateHabit,
        payload: {
          'id': habit.id,
          ...habit.toUpdateJson(),
          'created_at': habit.createdAt.toIso8601String(),
        },
      ),
    );
    await _refreshPendingCount();
    await _persistAndPushWidget();
    notifyListeners();
  }

  Future<String?> toggleArchive(Habit habit) =>
      updateHabit(habit.copyWith(isArchived: !habit.isArchived));

  Future<String?> deleteHabit(String habitId) async {
    final previousHabits = List<Habit>.from(_habits);
    final previousLogs = List<HabitLog>.from(_logs);
    _habits = _habits.where((h) => h.id != habitId).toList();
    _logs = _logs.where((l) => l.habitId != habitId).toList();
    notifyListeners();

    final uid = _activeUserId;
    final offlineNow = _shouldQueueLocally || habitId.startsWith('local-');
    if (offlineNow && uid != null) {
      await _deleteHabitOffline(habitId, userId: uid);
      return null;
    }

    try {
      await _repo.deleteHabit(habitId);
      await _reminders.cancelReminder(habitId);
      unawaited(_persistAndPushWidget());
      return null;
    } catch (e) {
      if ((isNetworkError(e) || isRlsOrAuthSessionError(e)) && uid != null) {
        if (isNetworkError(e)) _connectivity?.markOfflineFromError();
        await _deleteHabitOffline(habitId, userId: uid);
        return null;
      }
      _habits = previousHabits;
      _logs = previousLogs;
      notifyListeners();
      return friendlyErrorMessage(e);
    }
  }

  Future<void> _deleteHabitOffline(
    String habitId, {
    required String userId,
  }) async {
    _isOffline = true;
    await _reminders.cancelReminder(habitId);
    await _syncQueue.enqueue(
      userId,
      PendingSyncOp(
        id: 'op-del-${DateTime.now().microsecondsSinceEpoch}',
        type: SyncOpType.deleteHabit,
        payload: {'habit_id': habitId},
      ),
    );
    await _refreshPendingCount();
    await _persistAndPushWidget();
    notifyListeners();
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
