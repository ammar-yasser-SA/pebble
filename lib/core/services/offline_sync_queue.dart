import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum SyncOpType { createHabit, updateHabit, deleteHabit, setLogCount }

class PendingSyncOp {
  const PendingSyncOp({
    required this.id,
    required this.type,
    required this.payload,
  });

  final String id;
  final SyncOpType type;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'payload': payload,
      };

  factory PendingSyncOp.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? '';
    final type = SyncOpType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => SyncOpType.setLogCount,
    );
    return PendingSyncOp(
      id: json['id'] as String? ?? '',
      type: type,
      payload: Map<String, dynamic>.from(json['payload'] as Map? ?? const {}),
    );
  }
}

/// Persistent per-user outbox of habit mutations created while offline.
abstract class OfflineSyncQueue {
  Future<List<PendingSyncOp>> load(String userId);
  Future<void> enqueue(String userId, PendingSyncOp op);
  Future<void> replaceAll(String userId, List<PendingSyncOp> ops);
  Future<void> clear(String userId);
}

class MemoryOfflineSyncQueue implements OfflineSyncQueue {
  final Map<String, List<PendingSyncOp>> _store = {};

  @override
  Future<List<PendingSyncOp>> load(String userId) async =>
      List.of(_store[userId] ?? const []);

  @override
  Future<void> enqueue(String userId, PendingSyncOp op) async {
    final list = List<PendingSyncOp>.from(_store[userId] ?? const []);
    _mergeOp(list, op);
    _store[userId] = list;
  }

  @override
  Future<void> replaceAll(String userId, List<PendingSyncOp> ops) async {
    if (ops.isEmpty) {
      _store.remove(userId);
    } else {
      _store[userId] = List.of(ops);
    }
  }

  @override
  Future<void> clear(String userId) async {
    _store.remove(userId);
  }
}

class PrefsOfflineSyncQueue implements OfflineSyncQueue {
  PrefsOfflineSyncQueue({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  String _keyFor(String userId) => 'happits_outbox_v1_$userId';

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<List<PendingSyncOp>> load(String userId) async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_keyFor(userId));
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PendingSyncOp.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> enqueue(String userId, PendingSyncOp op) async {
    final list = List<PendingSyncOp>.from(await load(userId));
    _mergeOp(list, op);
    await replaceAll(userId, list);
  }

  @override
  Future<void> replaceAll(String userId, List<PendingSyncOp> ops) async {
    try {
      final prefs = await _getPrefs();
      if (ops.isEmpty) {
        await prefs.remove(_keyFor(userId));
      } else {
        await prefs.setString(
          _keyFor(userId),
          jsonEncode(ops.map((o) => o.toJson()).toList()),
        );
      }
    } catch (_) {}
  }

  @override
  Future<void> clear(String userId) async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(_keyFor(userId));
    } catch (_) {}
  }
}

/// Coalesces redundant updates for the same habit/day to keep the sync outbox minimal.
void _mergeOp(List<PendingSyncOp> list, PendingSyncOp op) {
  if (op.type == SyncOpType.setLogCount) {
    final hid = op.payload['habit_id'];
    final date = op.payload['completed_on'];
    list.removeWhere(
      (existing) =>
          existing.type == SyncOpType.setLogCount &&
          existing.payload['habit_id'] == hid &&
          existing.payload['completed_on'] == date,
    );
  } else if (op.type == SyncOpType.deleteHabit) {
    final hid = op.payload['habit_id'] as String? ?? '';
    if (hid.startsWith('local-')) {
      // Created and deleted offline before ever reaching Supabase -> drop all ops for it.
      list.removeWhere(
        (existing) =>
            existing.payload['habit_id'] == hid ||
            existing.payload['local_id'] == hid,
      );
      return;
    }
  }
  list.add(op);
}
