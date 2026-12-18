class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
  });

  final String id;
  final String email;
  final String displayName;

  String get greetingName {
    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) {
      return trimmed.split(RegExp(r'\s+')).first;
    }
    final prefix = email.split('@').first;
    return prefix.isEmpty ? 'friend' : prefix;
  }

  UserProfile copyWith({
    String? id,
    String? email,
    String? displayName,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
    );
  }
}
