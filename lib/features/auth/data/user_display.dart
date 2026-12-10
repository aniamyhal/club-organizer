import 'package:firebase_auth/firebase_auth.dart';

class UserDisplay {
  const UserDisplay({
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.initials,
    required this.email,
    required this.photoUrl,
    this.phone = '',
  });

  final String firstName;
  final String lastName;
  final String fullName;
  final String initials;
  final String email;
  final String? photoUrl;
  final String phone;

  factory UserDisplay.fromUser(User? user) {
    if (user == null) {
      return const UserDisplay(
        firstName: '',
        lastName: '',
        fullName: '',
        initials: '',
        email: '',
        photoUrl: null,
      );
    }

    final nameParts = (user.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final firstName = nameParts.isEmpty ? '' : nameParts.first;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    return UserDisplay.fromNames(
      firstName: firstName,
      lastName: lastName,
      email: (user.email ?? '').trim(),
      photoUrl: user.photoURL,
    );
  }

  /// Створює відображення з окремих імені та прізвища, без розбору
  /// `displayName` по пробілах.
  factory UserDisplay.fromNames({
    required String firstName,
    required String lastName,
    required String email,
    String? photoUrl,
    String phone = '',
  }) {
    final normalizedEmail = email.trim();
    final emailName = normalizedEmail.split('@').first;
    final composedName = [
      firstName,
      lastName,
    ].where((part) => part.isNotEmpty).join(' ');
    final fullName = composedName.isEmpty ? emailName : composedName;
    final normalizedPhotoUrl = photoUrl?.trim();

    return UserDisplay(
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      initials: _initials(
        firstName: firstName,
        lastName: lastName,
        emailName: emailName,
      ),
      email: normalizedEmail,
      photoUrl: normalizedPhotoUrl == null || normalizedPhotoUrl.isEmpty
          ? null
          : normalizedPhotoUrl,
      phone: phone.trim(),
    );
  }

  UserDisplay copyWith({
    String? firstName,
    String? lastName,
    String? fullName,
    String? initials,
    String? email,
    String? photoUrl,
    String? phone,
    bool clearPhoto = false,
  }) {
    return UserDisplay(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      initials: initials ?? this.initials,
      email: email ?? this.email,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      phone: phone ?? this.phone,
    );
  }

  static String _initials({
    required String firstName,
    required String lastName,
    required String emailName,
  }) {
    if (firstName.isEmpty && lastName.isEmpty) {
      return _initialsForEmailName(emailName);
    }
    return [firstName, lastName]
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase())
        .join();
  }

  static String _initialsForEmailName(String emailName) {
    final parts = emailName
        .split(RegExp(r'[\s._-]+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    return parts.map((part) => part[0].toUpperCase()).join();
  }
}
