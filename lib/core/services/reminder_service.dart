import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/habit.dart';

/// Abstraction for scheduling local habit reminders (swappable with [NoopReminderService] in tests/demo).
abstract class ReminderService {
  Future<void> initialize();
  Future<bool> requestPermissionIfNeeded();
  Future<void> syncReminder(Habit habit);
  Future<void> cancelReminder(String habitId);
  Future<void> cancelAll();
}

class NoopReminderService implements ReminderService {
  const NoopReminderService();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissionIfNeeded() async => true;

  @override
  Future<void> syncReminder(Habit habit) async {}

  @override
  Future<void> cancelReminder(String habitId) async {}

  @override
  Future<void> cancelAll() async {}
}

class LocalReminderService implements ReminderService {
  LocalReminderService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'happits_daily_reminders';
  static const _channelName = 'Habit reminders';
  static const _channelDesc = 'Daily reminders to check in on your habits.';

  int _idFor(String habitId) => habitId.hashCode & 0x7FFFFFFF;

  @override
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    try {
      tz_data.initializeTimeZones();
      _configureLocalTimezone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings =
          InitializationSettings(android: androidInit, iOS: iosInit);

      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      // Never block or freeze habit creation if platform notification init fails.
    }
  }

  /// Resolves a timezone location matching the device's current UTC offset
  /// without requiring a native timezone channel plugin.
  void _configureLocalTimezone() {
    final offset = DateTime.now().timeZoneOffset;
    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.currentTimeZone.offset == offset.inMilliseconds) {
        tz.setLocalLocation(entry.value);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  @override
  Future<bool> requestPermissionIfNeeded() async {
    if (kIsWeb) return false;
    await initialize();

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? true;
    }

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(alert: true, sound: true);
      return granted ?? false;
    }

    return true;
  }

  @override
  Future<void> syncReminder(Habit habit) async {
    if (kIsWeb) return;

    final timeStr = habit.reminderTime;
    final hasReminder =
        !habit.isArchived && timeStr != null && timeStr.isNotEmpty;

    // Fast path: never pay timezone DB decompression or native plugin IPC
    // when creating/editing a habit that has no reminder set.
    if (!hasReminder) {
      if (_initialized) {
        await cancelReminder(habit.id);
      }
      return;
    }

    await initialize();
    if (!_initialized) return;

    final parsed = parseHourMinute(timeStr);
    if (parsed == null) return;

    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        parsed.$1,
        parsed.$2,
      );
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        _idFor(habit.id),
        habit.title,
        habit.description.isNotEmpty
            ? habit.description
            : 'Still space for ${habit.title} today — keep your momentum alive.',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Keep habit creation/updates resilient even if OS denies or fails scheduling.
    }
  }

  @override
  Future<void> cancelReminder(String habitId) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(_idFor(habitId));
    } catch (_) {}
  }

  @override
  Future<void> cancelAll() async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  static (int, int)? parseHourMinute(String raw) {
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (h, m);
  }
}
