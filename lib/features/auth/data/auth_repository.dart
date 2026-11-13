import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  static final StreamController<User?> _controller =
      StreamController<User?>.broadcast();

  AuthRepository({
    FirebaseAuth Function()? authProvider,
    FirebaseAnalytics Function()? analyticsProvider,
  }) : _authProvider = authProvider ?? (() => FirebaseAuth.instance),
       _analyticsProvider =
           analyticsProvider ?? (() => FirebaseAnalytics.instance);

  final FirebaseAuth Function() _authProvider;
  final FirebaseAnalytics Function() _analyticsProvider;

  FirebaseAuth get _auth => _authProvider();
  FirebaseAnalytics get _analytics => _analyticsProvider();

  User? get currentUser => _auth.currentUser;

  Stream<User?> userChanges() {
    late final StreamController<User?> mergedController;
    StreamSubscription<User?>? authSubscription;
    StreamSubscription<User?>? controllerSubscription;

    mergedController = StreamController<User?>(
      onListen: () {
        authSubscription = _auth.userChanges().listen(
          mergedController.add,
          onError: mergedController.addError,
        );
        controllerSubscription = _controller.stream.listen(
          mergedController.add,
          onError: mergedController.addError,
        );
      },
      onCancel: () async {
        await authSubscription?.cancel();
        await controllerSubscription?.cancel();
      },
    );
    return mergedController.stream;
  }

  Future<void> updateDisplayName({
    required String firstName,
    required String lastName,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    await user.updateDisplayName('$firstName $lastName'.trim());
    await user.reload();
    _controller.add(_auth.currentUser);
  }

  Future<void> updatePhotoUrl(String? url) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    // Оновлюємо профіль у Firebase Auth
    await user.updateProfile(photoURL: url);
    // Перезавантажуємо дані користувача з сервера
    await user.reload();
    _controller.add(_auth.currentUser);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await user.updateDisplayName('$firstName $lastName'.trim());
      await user.reload();
    }
    try {
      await _analytics.logSignUp(signUpMethod: 'email');
    } catch (_) {}
  }

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await _analytics.logLogin(loginMethod: 'email');
    } catch (_) {}
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordResetEmail({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    final email = user.email;
    if (email == null || email.isEmpty) {
      throw FirebaseAuthException(code: 'email-not-available');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }
}
