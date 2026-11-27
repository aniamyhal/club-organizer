import 'package:firebase_auth/firebase_auth.dart';

class UserDisplay {
  const UserDisplay({
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.initials,
    required this.email,
    required this.photoUrl,
  });

  final String firstName;
  final String lastName;
  final String fullName;
  final String initials;
  final String email;
  final String? photoUrl;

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
    final email = (user.email ?? '').trim();
    final emailName = email.split('@').first;
    final composedName = [
      firstName,
      lastName,
    ].where((part) => part.isNotEmpty).join(' ');
    final fullName = composedName.isEmpty ? emailName : composedName;

    return UserDisplay(
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      initials: _initials(
        firstName: firstName,
        lastName: lastName,
        emailName: emailName,
      ),
      email: email,
      photoUrl: user.photoURL,
    );
  }

  UserDisplay copyWith({
    String? firstName,
    String? lastName,
    String? fullName,
    String? initials,
    String? email,
    String? photoUrl,
    bool clearPhoto = false,
  }) {
    return UserDisplay(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      initials: initials ?? this.initials,
      email: email ?? this.email,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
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
