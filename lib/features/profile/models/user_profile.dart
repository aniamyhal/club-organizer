/// Профіль користувача з документа `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.photoUrl,
  });

  final String firstName;
  final String lastName;
  final String phone;
  final String? photoUrl;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final photoUrl = (map['photoUrl'] as String?)?.trim();
    return UserProfile(
      firstName: (map['firstName'] as String?)?.trim() ?? '',
      lastName: (map['lastName'] as String?)?.trim() ?? '',
      phone: (map['phone'] as String?)?.trim() ?? '',
      photoUrl: photoUrl == null || photoUrl.isEmpty ? null : photoUrl,
    );
  }

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? photoUrl,
    bool clearPhoto = false,
  }) {
    return UserProfile(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      photoUrl: clearPhoto ? null : photoUrl ?? this.photoUrl,
    );
  }
}
