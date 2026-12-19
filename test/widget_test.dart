import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:happits/app.dart';
import 'package:happits/core/services/connectivity_service.dart';
import 'package:happits/core/utils/date_utils.dart';
import 'package:happits/data/models/habit.dart';
import 'package:happits/data/models/habit_log.dart';
import 'package:happits/data/models/user_profile.dart';
import 'package:happits/data/repositories/auth_repository.dart';
import 'package:happits/data/repositories/habit_repository.dart';
import 'package:happits/shared/widgets/pebble_artwork.dart';
import 'package:happits/state/app_controllers.dart';

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<UserProfile?>.broadcast();
  final _recoveryController = StreamController<bool>.broadcast();
  UserProfile? _user;
  String? lastUpdatedPassword;

  @override
  UserProfile? get currentUser => _user;

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  @override
  Stream<bool> get passwordRecoveryEvents => _recoveryController.stream;

  void triggerPasswordRecovery() => _recoveryController.add(true);

  @override
  Future<void> updatePassword(String newPassword) async {
    lastUpdatedPassword = newPassword;
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    _user = UserProfile(id: 'u1', email: email.trim(), displayName: 'Mina');
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
    String? pinSalt,
    String? pinHash,
  }) async {
    _user = UserProfile(
      id: 'u1',
      email: email.trim(),
      displayName: displayName.trim(),
    );
    _controller.add(_user);
    return SignUpOutcome(requiresEmailVerification: false, profile: _user);
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<UserProfile> updateDisplayName(String displayName) async {
    _user = _user!.copyWith(displayName: displayName.trim());
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<void> saveRemotePin({
    required String pinSalt,
    required String pinHash,
  }) async {}

  @override
  Future<RemotePinData?> fetchRemotePin(String userId) async => null;

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
    _recoveryController.close();
  }
}

class _FakeHabitRepository implements HabitRepository {
  final List<Habit> _habits = [
    Habit(
      id: 'h1',
      userId: 'u1',
      title: 'Morning stretch',
      description: 'Morning',
      iconKey: 'spa',
      colorKey: 'sage',
      createdAt: HappitsDateUtils.today().subtract(const Duration(days: 5)),
    ),
  ];
  final List<HabitLog> _logs = [];
  int _nextId = 2;

  @override
  Future<List<Habit>> fetchHabits() async => List.of(_habits);

  @override
  Future<List<HabitLog>> fetchLogsSince(DateTime sinceDate) async =>
      List.of(_logs);

  @override
  Future<Habit> createHabit(HabitDraft draft, {required String userId}) async {
    final habit = Habit(
      id: 'h${_nextId++}',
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
  Future<List<Habit>> createHabitsBatch(
    List<HabitDraft> drafts, {
    required String userId,
  }) async {
    final out = <Habit>[];
    for (final d in drafts) {
      out.add(await createHabit(d, userId: userId));
    }
    return out;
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
      id: 'log-$habitId-$iso',
      habitId: habitId,
      userId: userId,
      completedOn: date,
      count: count,
    );
    _logs.add(log);
    return log;
  }
}

void main() {
  testWidgets('shows setup screen with animated Pebble cairn when Supabase keys are absent',
      (tester) async {
    final themeController = ThemeController();
    await tester.pumpWidget(
      HappitsApp(
        isConfigured: false,
        themeController: themeController,
        useSystemFont: true,
      ),
    );

    expect(find.text('Connect your Supabase project'), findsOneWidget);
    expect(find.byType(AnimatedPebbleCairn), findsOneWidget);
  });

  testWidgets('plays opening Pebble splash animation and transitions to app',
      (tester) async {
    final themeController = ThemeController();
    await tester.pumpWidget(
      HappitsApp(
        isConfigured: false,
        themeController: themeController,
        useSystemFont: true,
        showLaunchSplash: true,
      ),
    );

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Small stones. Daily paths.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Small stones. Daily paths.'), findsNothing);
    expect(find.text('Connect your Supabase project'), findsOneWidget);
  });

  testWidgets('email-only welcome, sign in, check-off, and 4 tabs (no demo)',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _FakeAuthRepository();
    final habitRepo = _FakeHabitRepository();
    final authController = AuthController(authRepo);
    final habitController = HabitController(habitRepo);
    final themeController = ThemeController();
    addTearDown(() {
      authController.dispose();
      habitController.dispose();
      themeController.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      HappitsApp(
        isConfigured: true,
        authController: authController,
        habitController: habitController,
        themeController: themeController,
        useSystemFont: true,
      ),
    );

    expect(find.text('One small habit\nat a time.'), findsOneWidget);
    expect(find.text('Try interactive demo'), findsNothing);

    await tester.tap(find.text('Already have an account? Link with email'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Link existing account'), findsOneWidget);
    final linkBtn = find.widgetWithText(FilledButton, 'Link this device');
    await tester.ensureVisible(linkBtn);
    await tester.tap(linkBtn);
    await tester.pump();
    expect(find.text('Enter your email address.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'mina@happits.app');
    await tester.enterText(fields.at(1), 'Secure123');
    await tester.enterText(fields.at(2), '2468');
    await tester.enterText(fields.at(3), '2468');
    await tester.ensureVisible(linkBtn);
    await tester.tap(linkBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('0/1'), findsOneWidget);
    expect(find.text('Morning stretch'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Complete Morning stretch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 560));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Full luster.'), findsOneWidget);
    await tester.tap(find.text('Done for today'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('1/1'), findsOneWidget);

    await tester.tap(find.text('Habits'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Active (1)'), findsOneWidget);

    await tester.tap(find.text('Insights'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Consistency'), findsOneWidget);
    expect(find.text('By habit'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('mina@happits.app'), findsOneWidget);

    // Lock app -> returns to 4-box device PIN login -> typing 4-digit PIN unlocks online!
    final lockBtn = find.widgetWithText(FilledButton, 'Lock app');
    await tester.ensureVisible(lockBtn);
    await tester.tap(lockBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('device_pin_field')), '2468');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('1/1'), findsOneWidget);
  });

  testWidgets('enforces strong password and 4-digit PIN rules on sign-up',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _FakeAuthRepository();
    final habitRepo = _FakeHabitRepository();
    final authController = AuthController(authRepo);
    final habitController = HabitController(habitRepo);
    final themeController = ThemeController();
    addTearDown(() {
      authController.dispose();
      habitController.dispose();
      themeController.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      HappitsApp(
        isConfigured: true,
        authController: authController,
        habitController: habitController,
        themeController: themeController,
        useSystemFont: true,
      ),
    );

    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Mina');
    await tester.enterText(fields.at(1), 'mina@happits.app');
    await tester.enterText(fields.at(2), 'weak');
    await tester.enterText(fields.at(3), '12');
    final createBtn = find.widgetWithText(FilledButton, 'Create profile');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pump();

    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(find.text('Enter a 4-digit numeric PIN.'), findsOneWidget);
  });

  testWidgets('shows animated global offline pill across screens when Wi-Fi drops',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final net = StaticConnectivityService(initialOnline: true);
    final conn = ConnectivityController(net);
    final authRepo = _FakeAuthRepository();
    final habitRepo = _FakeHabitRepository();
    final authController = AuthController(authRepo, connectivity: conn);
    final habitController = HabitController(habitRepo, connectivity: conn);
    final themeController = ThemeController();
    addTearDown(() {
      authController.dispose();
      habitController.dispose();
      themeController.dispose();
      conn.dispose();
      net.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      HappitsApp(
        isConfigured: true,
        authController: authController,
        habitController: habitController,
        connectivityController: conn,
        themeController: themeController,
        useSystemFont: true,
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text('Offline — your habits stay safe on this phone.'),
      findsNothing,
    );

    // Wi-Fi drops mid-session
    net.setOnline(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(
      find.text('Offline — your habits stay safe on this phone.'),
      findsOneWidget,
    );

    // Wi-Fi returns
    net.setOnline(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('Back online · All caught up'), findsOneWidget);

    // Let auto-hide timer complete cleanly before test teardown
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('routes to UpdatePasswordScreen on password recovery deep link',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _FakeAuthRepository();
    final habitRepo = _FakeHabitRepository();
    final authController = AuthController(authRepo);
    final habitController = HabitController(habitRepo);
    final themeController = ThemeController();
    addTearDown(() {
      authController.dispose();
      habitController.dispose();
      themeController.dispose();
      authRepo.dispose();
    });

    await tester.pumpWidget(
      HappitsApp(
        isConfigured: true,
        authController: authController,
        habitController: habitController,
        themeController: themeController,
        useSystemFont: true,
      ),
    );

    authRepo.triggerPasswordRecovery();
    await tester.pumpAndSettle();

    expect(find.text('Set a new password'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'NewPass123');
    await tester.enterText(fields.at(1), 'NewPass123');
    await tester.tap(find.widgetWithText(FilledButton, 'Update password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(authRepo.lastUpdatedPassword, 'NewPass123');
    expect(authController.needsPasswordReset, isFalse);
  });
}
