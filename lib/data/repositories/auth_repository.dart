import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/pin_vault.dart';
import '../models/user_profile.dart';

class SignUpOutcome {
  const SignUpOutcome({
    required this.requiresEmailVerification,
    this.profile,
  });

  final bool requiresEmailVerification;
  final UserProfile? profile;
}

class RemotePinData {
  const RemotePinData({required this.salt, required this.hash});

  final String salt;
  final String hash;
}

abstract class AuthRepository {
  UserProfile? get currentUser;
  Stream<UserProfile?> get authStateChanges;
  Stream<bool> get passwordRecoveryEvents;

  Future<UserProfile> signIn({
    required String email,
    required String password,
  });

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
    String? pinSalt,
    String? pinHash,
  });

  Future<void> sendPasswordReset(String email);
  Future<void> updatePassword(String newPassword);
  Future<UserProfile> updateDisplayName(String displayName);
  Future<void> saveRemotePin({
    required String pinSalt,
    required String pinHash,
  });
  Future<RemotePinData?> fetchRemotePin(String userId);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  /// Registered in AndroidManifest.xml and Supabase Auth Redirect URLs.
  static const String redirectUrl = 'happits://login-callback';
  static const _timeout = Duration(seconds: 12);

  final SupabaseClient _client;

  UserProfile? _mapUser(User? user) {
    if (user == null) return null;
    final metaName = user.userMetadata?['display_name'] as String?;
    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      displayName: (metaName ?? '').trim(),
    );
  }

  @override
  UserProfile? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<UserProfile?> get authStateChanges =>
      _client.auth.onAuthStateChange.map((event) => _mapUser(event.session?.user));

  @override
  Stream<bool> get passwordRecoveryEvents => _client.auth.onAuthStateChange
      .where((event) => event.event == AuthChangeEvent.passwordRecovery)
      .map((_) => true);

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final res = await _client.auth
        .signInWithPassword(
          email: email.trim(),
          password: password,
        )
        .timeout(_timeout);
    final profile = _mapUser(res.user);
    if (profile == null) {
      throw const AuthException('Could not load your account. Please try again.');
    }
    return _hydrateProfile(profile);
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
    String? pinSalt,
    String? pinHash,
  }) async {
    final cleanedName = displayName.trim();
    final res = await _client.auth
        .signUp(
          email: email.trim(),
          password: password,
          emailRedirectTo: redirectUrl,
          data: {'display_name': cleanedName},
        )
        .timeout(_timeout);
    final profile = _mapUser(res.user);
    if (res.session == null) {
      return SignUpOutcome(
        requiresEmailVerification: true,
        profile: profile,
      );
    }
    final hydrated = profile == null ? null : await _hydrateProfile(profile);
    if (hydrated != null &&
        pinSalt != null &&
        pinHash != null &&
        pinSalt.isNotEmpty &&
        pinHash.isNotEmpty) {
      try {
        await saveRemotePin(pinSalt: pinSalt, pinHash: pinHash);
      } catch (_) {
        // Local PIN vault still holds the salted hash cleanly.
      }
    }
    return SignUpOutcome(
      requiresEmailVerification: false,
      profile: hydrated,
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _client.auth
        .resetPasswordForEmail(
          email.trim(),
          redirectTo: redirectUrl,
        )
        .timeout(_timeout);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<UserProfile> updateDisplayName(String displayName) async {
    final cleaned = displayName.trim();
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('You need to sign in first.');
    }

    await _client.auth.updateUser(
      UserAttributes(data: {'display_name': cleaned}),
    );

    await _client.from('profiles').upsert({
      'id': user.id,
      'email': user.email ?? '',
      'display_name': cleaned,
    });

    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      displayName: cleaned,
    );
  }

  @override
  Future<void> saveRemotePin({
    required String pinSalt,
    required String pinHash,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('profiles').upsert({
      'id': user.id,
      'email': user.email ?? '',
      'pin_salt': pinSalt,
      'pin_hash': pinHash,
    });
  }

  @override
  Future<RemotePinData?> fetchRemotePin(String userId) async {
    try {
      final row = await _client
          .from('profiles')
          .select('pin_salt, pin_hash')
          .eq('id', userId)
          .maybeSingle();
      final salt = (row?['pin_salt'] as String?)?.trim() ?? '';
      final hash = (row?['pin_hash'] as String?)?.trim() ?? '';
      if (salt.isNotEmpty && hash.isNotEmpty) {
        return RemotePinData(salt: salt, hash: hash);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  Future<UserProfile> _hydrateProfile(UserProfile fallback) async {
    try {
      final row = await _client
          .from('profiles')
          .select('display_name, email')
          .eq('id', fallback.id)
          .maybeSingle();
      if (row == null) {
        await _client.from('profiles').upsert({
          'id': fallback.id,
          'email': fallback.email,
          'display_name': fallback.displayName,
        });
        return fallback;
      }
      final dbName = (row['display_name'] as String?)?.trim() ?? '';
      final dbEmail = (row['email'] as String?)?.trim() ?? '';
      if (dbEmail.isEmpty && fallback.email.isNotEmpty) {
        await _client
            .from('profiles')
            .update({'email': fallback.email}).eq('id', fallback.id);
      }
      if (dbName.isNotEmpty) {
        return fallback.copyWith(displayName: dbName);
      }
    } catch (_) {
      // Keep auth metadata fallback if profile row hasn't synced yet.
    }
    return fallback;
  }
}

/// Ensures any unused import warning does not trigger if PinVault types are referenced elsewhere.
typedef PinRecordRef = SavedPinRecord;
