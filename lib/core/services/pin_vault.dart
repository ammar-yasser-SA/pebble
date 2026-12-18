import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/user_profile.dart';

class SavedPinRecord {
  const SavedPinRecord({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.pinSalt,
    required this.pinHash,
    this.deviceBound = true,
  });

  final String userId;
  final String email;
  final String displayName;
  final String pinSalt;
  final String pinHash;
  final bool deviceBound;

  UserProfile toUserProfile() => UserProfile(
        id: userId,
        email: email,
        displayName: displayName,
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'displayName': displayName,
        'pinSalt': pinSalt,
        'pinHash': pinHash,
        'deviceBound': deviceBound,
      };

  factory SavedPinRecord.fromJson(Map<String, dynamic> json) => SavedPinRecord(
        userId: json['userId'] as String? ?? '',
        email: json['email'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        pinSalt: json['pinSalt'] as String? ?? '',
        pinHash: json['pinHash'] as String? ?? '',
        deviceBound: json['deviceBound'] as bool? ?? false,
      );
}

/// Cryptographic helpers for device-bound 4-digit PIN hashing (salted SHA-256, never plaintext).
class PinCrypto {
  const PinCrypto._();

  static final RegExp validPinPattern = RegExp(r'^\d{4}$');

  static bool isValidPin(String pin) => validPinPattern.hasMatch(pin.trim());

  static String generateSalt({int lengthBytes = 16}) {
    final rng = Random.secure();
    final bytes = List<int>.generate(lengthBytes, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Stretched SHA-256 hash mixing per-device secret + per-user salt (2,048 rounds).
  /// Because `deviceSecret` never leaves the device, a hash cannot unlock any other phone.
  static String hashPin(
    String pin,
    String salt, {
    String deviceSecret = '',
  }) {
    final material = deviceSecret.isEmpty
        ? '$salt:${pin.trim()}'
        : '$deviceSecret:$salt:${pin.trim()}';
    var digest = sha256.convert(utf8.encode(material)).bytes;
    final roundSalt = utf8.encode(deviceSecret.isEmpty ? salt : '$deviceSecret:$salt');
    for (var i = 0; i < 2048; i++) {
      digest = sha256.convert([...digest, ...roundSalt]).bytes;
    }
    return base64UrlEncode(digest);
  }

  static bool verifyPin({
    required String pin,
    required String salt,
    required String expectedHash,
    String deviceSecret = '',
  }) {
    if (!isValidPin(pin) || salt.isEmpty || expectedHash.isEmpty) return false;
    final actual = hashPin(pin, salt, deviceSecret: deviceSecret);
    if (actual.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}

/// Local device-only vault storing device-bound salted PIN hashes for accounts on THIS device.
abstract class PinVault {
  Future<String> getDeviceSecret();
  Future<List<SavedPinRecord>> listSavedAccounts();
  Future<SavedPinRecord?> findByEmail(String email);
  Future<void> saveRecord(SavedPinRecord record);
  Future<void> removeByEmail(String email);
}

class MemoryPinVault implements PinVault {
  MemoryPinVault({String? deviceSecret})
      : _deviceSecret = deviceSecret ?? PinCrypto.generateSalt(lengthBytes: 32);

  final String _deviceSecret;
  final Map<String, SavedPinRecord> _records = {};

  @override
  Future<String> getDeviceSecret() async => _deviceSecret;

  @override
  Future<List<SavedPinRecord>> listSavedAccounts() async =>
      _records.values.toList(growable: false);

  @override
  Future<SavedPinRecord?> findByEmail(String email) async =>
      _records[email.trim().toLowerCase()];

  @override
  Future<void> saveRecord(SavedPinRecord record) async {
    _records[record.email.trim().toLowerCase()] = record;
  }

  @override
  Future<void> removeByEmail(String email) async {
    _records.remove(email.trim().toLowerCase());
  }
}

class PrefsPinVault implements PinVault {
  PrefsPinVault({SharedPreferences? prefs}) : _prefs = prefs;

  static const _storageKey = 'happits_pin_vault_v1';
  static const _deviceSecretKey = 'pebble_device_secret_v1';
  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<String> getDeviceSecret() async {
    final prefs = await _getPrefs();
    var secret = prefs.getString(_deviceSecretKey);
    if (secret == null || secret.isEmpty) {
      secret = PinCrypto.generateSalt(lengthBytes: 32);
      await prefs.setString(_deviceSecretKey, secret);
    }
    return secret;
  }

  Future<Map<String, SavedPinRecord>> _loadAll() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(
          k,
          SavedPinRecord.fromJson(Map<String, dynamic>.from(v as Map)),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeAll(Map<String, SavedPinRecord> map) async {
    try {
      final prefs = await _getPrefs();
      final encoded = jsonEncode(map.map((k, v) => MapEntry(k, v.toJson())));
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }

  @override
  Future<List<SavedPinRecord>> listSavedAccounts() async =>
      (await _loadAll()).values.toList(growable: false);

  @override
  Future<SavedPinRecord?> findByEmail(String email) async {
    final all = await _loadAll();
    return all[email.trim().toLowerCase()];
  }

  @override
  Future<void> saveRecord(SavedPinRecord record) async {
    final all = await _loadAll();
    all[record.email.trim().toLowerCase()] = record;
    await _writeAll(all);
  }

  @override
  Future<void> removeByEmail(String email) async {
    final all = await _loadAll();
    all.remove(email.trim().toLowerCase());
    await _writeAll(all);
  }
}
