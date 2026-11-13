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
    final displayName = user?.displayName?.trim() ?? '';
    final email = user?.email?.trim() ?? '';
    final photoUrl = user?.photoURL;

    if (displayName.isEmpty) {
      final emailName = email.split('@').first;
      return UserDisplay(
        firstName: '',
        lastName: '',
        fullName: emailName,
        initials: _initialsForEmailName(emailName),
        email: email,
        photoUrl: photoUrl,
      );
    }

    final firstSpace = displayName.indexOf(' ');
    final firstName = firstSpace == -1
        ? displayName
        : displayName.substring(0, firstSpace);
    final lastName = firstSpace == -1
        ? ''
        : displayName.substring(firstSpace + 1).trim();
    final fullName = lastName.isEmpty ? firstName : '$firstName $lastName';
    final initials = [firstName, lastName]
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase())
        .join();

    return UserDisplay(
      firstName: firstName,
      lastName: lastName,
      fullName: fullName,
      initials: initials,
      email: email,
      photoUrl: photoUrl,
    );
  }

  static String _initialsForEmailName(String emailName) {
    final parts = emailName
        .split(RegExp(r'[\s._-]+'))
        .where((part) => part.isNotEmpty)
        .take(2);
    return parts.map((part) => part[0].toUpperCase()).join();
  }
}
