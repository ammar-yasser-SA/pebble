import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Abstraction for real-time network availability (backed by Android ConnectivityManager).
abstract class ConnectivityService {
  Stream<bool> get onStatusChanged;
  Future<bool> checkOnline();
}

class StaticConnectivityService implements ConnectivityService {
  StaticConnectivityService({bool initialOnline = true})
      : _online = initialOnline;

  final _controller = StreamController<bool>.broadcast();
  bool _online;

  void setOnline(bool value) {
    _online = value;
    _controller.add(value);
  }

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  Future<bool> checkOnline() async => _online;

  void dispose() => _controller.close();
}

class NativeConnectivityService implements ConnectivityService {
  const NativeConnectivityService();

  static const _events = EventChannel('com.happits.happits/connectivity');
  static const _methods = MethodChannel('com.happits.happits/widget');

  @override
  Stream<bool> get onStatusChanged {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const Stream<bool>.empty();
    }
    return _events
        .receiveBroadcastStream()
        .map((event) => event == true)
        .handleError((_) {});
  }

  @override
  Future<bool> checkOnline() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    try {
      final res = await _methods.invokeMethod<bool>('isOnline');
      return res ?? true;
    } catch (_) {
      return true;
    }
  }
}

enum SyncBannerPhase { hidden, offline, syncing, synced }

/// Reactive app-wide connectivity state driving the global animated status pill
/// and automatic offline-queue sync when Wi-Fi returns.
class ConnectivityController extends ChangeNotifier {
  ConnectivityController(
    this._service, {
    this.onReconnected,
  }) {
    _init();
  }

  final ConnectivityService _service;
  final Future<int> Function()? onReconnected;

  StreamSubscription<bool>? _sub;
  Timer? _hideTimer;

  bool _isOnline = true;
  bool _wasOffline = false;
  SyncBannerPhase _phase = SyncBannerPhase.hidden;
  int _pendingSyncCount = 0;
  int _lastSyncedCount = 0;

  bool get isOnline => _isOnline;
  SyncBannerPhase get phase => _phase;
  int get pendingSyncCount => _pendingSyncCount;
  int get lastSyncedCount => _lastSyncedCount;

  Future<void> _init() async {
    final online = await _service.checkOnline();
    _applyOnlineState(online, initial: true);
    _sub = _service.onStatusChanged.listen(
      (online) => _applyOnlineState(online, initial: false),
    );
  }

  void setPendingCount(int count) {
    if (_pendingSyncCount == count) return;
    _pendingSyncCount = count;
    notifyListeners();
  }

  void markOfflineFromError() {
    if (_isOnline) {
      _applyOnlineState(false, initial: false);
    }
  }

  Future<void> _applyOnlineState(bool online, {required bool initial}) async {
    if (!online) {
      _hideTimer?.cancel();
      _isOnline = false;
      _wasOffline = true;
      _phase = SyncBannerPhase.offline;
      notifyListeners();
      return;
    }

    final cameBackOnline = !initial && (_wasOffline || !_isOnline);
    _isOnline = true;

    if (cameBackOnline) {
      _wasOffline = false;
      _hideTimer?.cancel();
      _phase = SyncBannerPhase.syncing;
      notifyListeners();

      var synced = 0;
      if (onReconnected != null) {
        try {
          synced = await onReconnected!();
        } catch (_) {}
      }

      if (!_isOnline) return; // Lost network again during sync.
      _lastSyncedCount = synced;
      _phase = SyncBannerPhase.synced;
      notifyListeners();

      _hideTimer = Timer(const Duration(milliseconds: 2800), () {
        if (_isOnline && _phase == SyncBannerPhase.synced) {
          _phase = SyncBannerPhase.hidden;
          notifyListeners();
        }
      });
    } else if (_phase == SyncBannerPhase.offline) {
      _phase = SyncBannerPhase.hidden;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
