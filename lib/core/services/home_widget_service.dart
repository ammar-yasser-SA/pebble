import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Compact snapshot pushed to the native Android Home Screen AppWidget.
class WidgetProgressPayload {
  const WidgetProgressPayload({
    required this.completedCount,
    required this.totalCount,
    required this.nextHabits,
    required this.dateLabel,
  });

  final int completedCount;
  final int totalCount;
  final List<String> nextHabits;
  final String dateLabel;

  int get percent =>
      totalCount == 0 ? 0 : ((completedCount / totalCount) * 100).round();

  Map<String, dynamic> toMap() => {
        'completedCount': completedCount,
        'totalCount': totalCount,
        'percent': percent,
        'nextHabits': nextHabits.take(3).toList(growable: false),
        'dateLabel': dateLabel,
      };
}

/// Bridge to the native Android AppWidget via MethodChannel (no third-party plugin required).
abstract class HomeWidgetService {
  Future<void> updateSummary(WidgetProgressPayload payload);
  Future<void> clearSummary();

  /// Returns an optional launch action (e.g., `new_habit`) if the app was opened from a widget button.
  Future<String?> consumeLaunchAction();
}

class NoopHomeWidgetService implements HomeWidgetService {
  const NoopHomeWidgetService();

  @override
  Future<void> updateSummary(WidgetProgressPayload payload) async {}

  @override
  Future<void> clearSummary() async {}

  @override
  Future<String?> consumeLaunchAction() async => null;
}

class MethodChannelHomeWidgetService implements HomeWidgetService {
  const MethodChannelHomeWidgetService();

  static const _channel = MethodChannel('com.happits.happits/widget');

  @override
  Future<void> updateSummary(WidgetProgressPayload payload) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('updateWidget', payload.toMap());
    } catch (_) {
      // Widget updates are best-effort and never break in-app flows.
    }
  }

  @override
  Future<void> clearSummary() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('clearWidget');
    } catch (_) {}
  }

  @override
  Future<String?> consumeLaunchAction() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel.invokeMethod<String>('consumeLaunchAction');
    } catch (_) {
      return null;
    }
  }
}
