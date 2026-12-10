import 'package:firebase_auth/firebase_auth.dart';

/// Помилка авторизації з машинним кодом, який перекладає
/// `authErrorMessage()` у зрозумілий текст для користувача.
class AuthException implements Exception {
  const AuthException(this.code);

  final String code;

  @override
  String toString() => 'AuthException($code)';
}

/// Репозиторій авторизації поверх Firebase Authentication.
///
/// [auth] можна передати в тестах, щоб працювати без ініціалізованого
/// Firebase-застосунку. У робочому режимі використовується
/// [FirebaseAuth.instance].
class AuthRepository {
  AuthRepository({this.auth});

  final FirebaseAuth? auth;

  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;

  Stream<User?> authStateChanges() => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  Future<void> signIn({required String email, required String password}) async {
    await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user ?? _firebaseAuth.currentUser;
    if (user == null) throw const AuthException('no-current-user');

    final displayName = _composeName(firstName, lastName);
    if (displayName.isNotEmpty) await user.updateDisplayName(displayName);
  }

  Future<void> sendPasswordResetEmail({required String email}) {
    return _firebaseAuth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String email,
  }) async {
    final user = _requireCurrentUser();

    final displayName = _composeName(firstName, lastName);
    if (displayName.isNotEmpty && displayName != user.displayName) {
      await user.updateDisplayName(displayName);
    }

    final normalizedEmail = email.trim();
    final currentEmail = user.email?.trim() ?? '';
    if (normalizedEmail.isNotEmpty &&
        normalizedEmail.toLowerCase() != currentEmail.toLowerCase()) {
      // Firebase надсилає лист для підтвердження зміни адреси.
      await user.verifyBeforeUpdateEmail(normalizedEmail);
    }
  }

  Future<void> updatePhotoUrl(String? url) async {
    final user = _requireCurrentUser();
    final trimmed = url?.trim();
    // Порожній рядок надійніше очищає фото на web, ніж `null`.
    await user.updatePhotoURL(
      trimmed == null || trimmed.isEmpty ? '' : trimmed,
    );
    // Без reload() властивість photoURL у поточному екземплярі User
    // може лишитися старою, і UI покаже видалене фото.
    await user.reload();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _requireCurrentUser();
    final email = user.email;
    if (email == null || email.isEmpty) {
      throw const AuthException('email-not-available');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  Future<void> signOut() => _firebaseAuth.signOut();

  User _requireCurrentUser() {
    final user = _firebaseAuth.currentUser;
    if (user == null) throw const AuthException('no-current-user');
    return user;
  }

  static String _composeName(String firstName, String lastName) {
    return [
      firstName.trim(),
      lastName.trim(),
    ].where((part) => part.isNotEmpty).join(' ');
  }
}
