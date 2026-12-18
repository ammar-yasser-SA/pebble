import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:happits/core/services/connectivity_service.dart';
import 'package:happits/core/services/habit_cache.dart';
import 'package:happits/core/services/offline_sync_queue.dart';
import 'package:happits/core/services/pin_vault.dart';
import 'package:happits/core/services/sound_effects_service.dart';
import 'package:happits/core/utils/date_utils.dart';
import 'package:happits/data/models/habit.dart';
import 'package:happits/data/models/habit_log.dart';
import 'package:happits/data/models/user_profile.dart';
import 'package:happits/data/repositories/auth_repository.dart';
import 'package:happits/data/repositories/habit_repository.dart';
import 'package:happits/state/app_controllers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _OfflineAuthRepo implements AuthRepository {
  @override
  UserProfile? get currentUser => null;

  @override
  Stream<UserProfile?> get authStateChanges => const Stream.empty();

  @override
  Stream<bool> get passwordRecoveryEvents => const Stream.empty();

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    throw AuthRetryableFetchException(
      message:
          "ClientException with SocketException: Failed host lookup: 'example.supabase.co'",
    );
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
    String? pinSalt,
    String? pinHash,
  }) async {
    throw const SocketException('Offline');
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String newPassword) async {}

  @override
  Future<UserProfile> updateDisplayName(String displayName) async =>
      UserProfile(id: 'u1', email: 'a@b.com', displayName: displayName);

  @override
  Future<void> saveRemotePin({
    required String pinSalt,
    required String pinHash,
  }) async {}

  @override
  Future<RemotePinData?> fetchRemotePin(String userId) async => null;

  @override
  Future<void> signOut() async {}
}

class _SyncTestHabitRepo implements HabitRepository {
  final List<Habit> remoteHabits = [];
  final List<HabitLog> remoteLogs = [];
  int _nextId = 100;

  @override
  Future<List<Habit>> fetchHabits() async => List.of(remoteHabits);

  @override
  Future<List<HabitLog>> fetchLogsSince(DateTime sinceDate) async =>
      List.of(remoteLogs);

  @override
  Future<Habit> createHabit(HabitDraft draft, {required String userId}) async {
    final created = Habit(
      id: 'srv-${_nextId++}',
      userId: userId,
      title: draft.title,
      description: draft.description,
      iconKey: draft.iconKey,
      colorKey: draft.colorKey,
      frequency: draft.frequency,
      targetDays: draft.targetDays,
      targetCount: draft.targetCount,
      reminderTime: draft.reminderTime,
      createdAt: DateTime(2026, 12, 18),
    );
    remoteHabits.add(created);
    return created;
  }

  int batchCallCount = 0;

  @override
  Future<List<Habit>> createHabitsBatch(
    List<HabitDraft> drafts, {
    required String userId,
  }) async {
    batchCallCount++;
    final out = <Habit>[];
    for (final d in drafts) {
      out.add(await createHabit(d, userId: userId));
    }
    return out;
  }

  @override
  Future<Habit> updateHabit(Habit habit) async {
    final i = remoteHabits.indexWhere((h) => h.id == habit.id);
    if (i >= 0) remoteHabits[i] = habit;
    return habit;
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    remoteHabits.removeWhere((h) => h.id == habitId);
  }

  @override
  Future<HabitLog?> setLogCount({
    required String habitId,
    required String userId,
    required DateTime date,
    required int count,
  }) async {
    final iso = HappitsDateUtils.toIsoDate(date);
    remoteLogs.removeWhere((l) => l.habitId == habitId && l.dateKey == iso);
    if (count <= 0) return null;
    final log = HabitLog(
      id: 'srv-log-$habitId-$iso',
      habitId: habitId,
      userId: userId,
      completedOn: date,
      count: count,
    );
    remoteLogs.add(log);
    return log;
  }
}

void main() {
  group('PinCrypto & friendly network errors', () {
    test('hashes and verifies 4-digit PINs with unique per-user salts', () {
      final salt1 = PinCrypto.generateSalt();
      final salt2 = PinCrypto.generateSalt();
      expect(salt1, isNot(equals(salt2)));

      final hash1 = PinCrypto.hashPin('2486', salt1);
      final hash2 = PinCrypto.hashPin('2486', salt2);
      expect(hash1, isNot(equals(hash2)));

      expect(
        PinCrypto.verifyPin(pin: '2486', salt: salt1, expectedHash: hash1),
        isTrue,
      );
      expect(
        PinCrypto.verifyPin(pin: '9999', salt: salt1, expectedHash: hash1),
        isFalse,
      );
      expect(PinCrypto.isValidPin('123'), isFalse);
      expect(PinCrypto.isValidPin('12ab'), isFalse);
      expect(PinCrypto.isValidPin('0042'), isTrue);
    });

    test('never leaks raw Supabase hostnames on offline AuthException', () {
      final err = AuthRetryableFetchException(
        message:
            "ClientException with SocketException: Failed host lookup: 'secretref.supabase.co' (errno = 7)",
      );
      final msg = friendlyErrorMessage(err);
      expect(msg.contains('supabase.co'), isFalse);
      expect(msg.contains('SocketException'), isFalse);
      expect(msg.toLowerCase(), contains('pin'));
    });
  });

  group('Device-bound PIN unlock & sync queue replay', () {
    test(
        'unlocks saved account on THIS device via 4-digit PIN and refuses different device',
        () async {
      final deviceA = MemoryPinVault(deviceSecret: 'device-a-secret-key');
      final deviceB = MemoryPinVault(deviceSecret: 'device-b-different-key');
      final salt = PinCrypto.generateSalt();
      final recordForA = SavedPinRecord(
        userId: 'u-offline',
        email: 'ammar@happits.app',
        displayName: 'Ammar',
        pinSalt: salt,
        pinHash: PinCrypto.hashPin(
          '4321',
          salt,
          deviceSecret: await deviceA.getDeviceSecret(),
        ),
        deviceBound: true,
      );
      await deviceA.saveRecord(recordForA);
      // Even if the exact record is copied onto another phone, its device secret differs!
      await deviceB.saveRecord(recordForA);

      final authA = AuthController(_OfflineAuthRepo(), pinVault: deviceA);
      final authB = AuthController(_OfflineAuthRepo(), pinVault: deviceB);
      addTearDown(() {
        authA.dispose();
        authB.dispose();
      });

      expect(
        await authA.unlockWithPin(email: 'ammar@happits.app', pin: '0000'),
        isFalse,
      );
      expect(authA.isSignedIn, isFalse);

      // Different device with the exact same PIN + record MUST fail!
      expect(
        await authB.unlockWithPin(email: 'ammar@happits.app', pin: '4321'),
        isFalse,
      );
      expect(authB.isSignedIn, isFalse);

      // Original device with matching PIN unlocks cleanly
      expect(
        await authA.unlockWithPin(email: 'ammar@happits.app', pin: '4321'),
        isTrue,
      );
      expect(authA.isSignedIn, isTrue);
      expect(authA.user?.displayName, 'Ammar');

      // Locking returns to PIN gate without destroying device vault
      authA.lockApp();
      expect(authA.isSignedIn, isFalse);
      expect(authA.isLocked, isTrue);
      expect(
        await authA.unlockWithPin(email: 'ammar@happits.app', pin: '4321'),
        isTrue,
      );
      expect(authA.isSignedIn, isTrue);
    });

    test('queues offline habit creation + check-off and syncs with ID remap when Wi-Fi returns',
        () async {
      final net = StaticConnectivityService(initialOnline: false);
      final repo = _SyncTestHabitRepo();
      final queue = MemoryOfflineSyncQueue();
      late final HabitController hc;
      final conn = ConnectivityController(
        net,
        onReconnected: () => hc.syncPendingChanges(),
      );
      hc = HabitController(
        repo,
        cache: const NoopHabitCache(),
        syncQueue: queue,
        connectivity: conn,
      );
      addTearDown(() {
        hc.dispose();
        conn.dispose();
        net.dispose();
      });

      // Wait for initial offline status check
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(conn.isOnline, isFalse);

      // Create habit and check it off while offline
      final today = HappitsDateUtils.today();
      expect(
        await hc.createHabit(
          const HabitDraft(title: 'Evening walk'),
          userId: 'u1',
        ),
        isNull,
      );
      expect(hc.activeHabits.length, 1);
      final localHabit = hc.activeHabits.first;
      expect(localHabit.id.startsWith('local-'), isTrue);

      expect(await hc.stepHabit(localHabit, userId: 'u1', date: today), isNull);
      expect(hc.isCompletedOn(localHabit, today), isTrue);
      expect(hc.pendingSyncCount, 2);
      expect(repo.remoteHabits, isEmpty);

      // Wi-Fi returns -> auto-sync replays create + check-off with remapped server ID!
      net.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(hc.pendingSyncCount, 0);
      expect(repo.remoteHabits.length, 1);
      expect(repo.remoteHabits.first.title, 'Evening walk');
      expect(repo.remoteLogs.length, 1);
      expect(repo.remoteLogs.first.habitId, repo.remoteHabits.first.id);
      expect(repo.remoteLogs.first.count, 1);
    });

    test(
        'queues locally instead of hitting Supabase RLS when unlocked via PIN without live JWT',
        () async {
      var hasLiveJwt = false;
      final net = StaticConnectivityService(initialOnline: true);
      final repo = _SyncTestHabitRepo();
      final queue = MemoryOfflineSyncQueue();
      final conn = ConnectivityController(net);
      final hc = HabitController(
        repo,
        cache: const NoopHabitCache(),
        syncQueue: queue,
        connectivity: conn,
        hasLiveAuthSession: () => hasLiveJwt,
      );
      addTearDown(() {
        hc.dispose();
        conn.dispose();
        net.dispose();
      });

      // Online, but unlocked via local PIN without a Supabase JWT -> must NOT call remote!
      final err = await hc.createHabit(
        const HabitDraft(title: 'Drink water'),
        userId: 'u-local-pin',
      );
      expect(err, isNull);
      expect(hc.activeHabits.length, 1);
      expect(hc.pendingSyncCount, 1);
      expect(repo.remoteHabits, isEmpty);

      // Once cloud session is linked again, sync pushes cleanly to Supabase
      hasLiveJwt = true;
      await hc.syncPendingChanges(refreshAfter: false);
      expect(hc.pendingSyncCount, 0);
      expect(repo.remoteHabits.length, 1);
      expect(repo.remoteHabits.first.title, 'Drink water');
    });

    test(
        'createHabitsBatchOptimistic renders all habits instantly and remaps IDs in 1 batch call',
        () async {
      final repo = _SyncTestHabitRepo();
      final hc = HabitController(repo, cache: const NoopHabitCache());
      addTearDown(hc.dispose);

      await hc.createHabitsBatchOptimistic(
        const [
          HabitDraft(title: 'Meditate'),
          HabitDraft(title: 'Stretch'),
        ],
        userId: 'u-batch',
      );

      // Visible immediately before background sync finishes!
      expect(hc.activeHabits.length, 2);
      expect(hc.activeHabits.map((h) => h.title), ['Meditate', 'Stretch']);

      // Let background single batch insert settle -> IDs seamlessly remapped to server IDs
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(repo.batchCallCount, 1);
      expect(repo.remoteHabits.length, 2);
      expect(hc.activeHabits.every((h) => h.id.startsWith('srv-')), isTrue);
    });

    test('SoundEffectsController plays add/complete chimes and respects mute toggle',
        () async {
      final played = <PebbleSound>[];
      final spyPlayer = _SpySoundPlayer(played);
      final sounds = SoundEffectsController(
        initialEnabled: true,
        player: spyPlayer,
      );
      final repo = _SyncTestHabitRepo();
      final hc = HabitController(
        repo,
        cache: const NoopHabitCache(),
        soundEffects: sounds,
      );
      addTearDown(() {
        hc.dispose();
        sounds.dispose();
      });

      // Adding habit triggers add chime
      await hc.createHabit(const HabitDraft(title: 'Read'), userId: 'u-snd');
      expect(played, [PebbleSound.add]);

      // Completing the only habit triggers 100% completion chord
      await hc.stepHabit(hc.activeHabits.first, userId: 'u-snd');
      expect(played, [PebbleSound.add, PebbleSound.complete]);

      // Turning off sounds suppresses all further audio effects
      sounds.setEnabled(false);
      await hc.createHabit(const HabitDraft(title: 'Walk'), userId: 'u-snd');
      expect(played, [PebbleSound.add, PebbleSound.complete]);
    });
  });
}

class _SpySoundPlayer implements SoundPlayer {
  _SpySoundPlayer(this.log);
  final List<PebbleSound> log;

  @override
  Future<void> play(PebbleSound sound) async {
    log.add(sound);
  }
}
