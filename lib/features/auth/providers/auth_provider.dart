import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../auth_form_utils.dart';
import '../data/auth_repository.dart';
import '../data/user_display.dart';

/// Стан автентифікації застосунку.
///
/// Слухає [FirebaseAuth.authStateChanges] через [AuthRepository] і є єдиним
/// джерелом істини для входу, реєстрації, відновлення пароля та виходу.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
    : _repository = repository ?? AuthRepository() {
    _subscription = _repository.authStateChanges().listen(_handleAuthChanged);
  }

  final AuthRepository _repository;
  final Completer<void> _initializedCompleter = Completer<void>();

  StreamSubscription<User?>? _subscription;
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  /// Поточний користувач Firebase або `null`, якщо сесії немає.
  User? get currentUser => _currentUser;

  /// Репозиторій, який використовує [ProfileProvider].
  AuthRepository get repository => _repository;

  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserDisplay get display => UserDisplay.fromUser(_currentUser);

  /// Завершується після першого повідомлення [FirebaseAuth.authStateChanges].
  ///
  /// Це дозволяє уникнути миготіння екрана входу під час старту застосунку.
  Future<void> initialize() {
    if (_initializedCompleter.isCompleted) return Future<void>.value();
    return _initializedCompleter.future;
  }

  Future<bool> login({required String email, required String password}) {
    return _run(() => _repository.signIn(email: email, password: password));
  }

  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) {
    return _run(
      () => _repository.signUp(
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
      ),
    );
  }

  Future<bool> requestPasswordReset({required String email}) {
    return _run(() => _repository.sendPasswordResetEmail(email: email));
  }

  Future<bool> logout() {
    return _run(_repository.signOut);
  }

  /// Перечитує поточного користувача після оновлення профілю.
  void refresh() {
    _currentUser = _repository.currentUser;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void _handleAuthChanged(User? user) {
    _currentUser = user;
    if (!_initializedCompleter.isCompleted) {
      _initializedCompleter.complete();
    }
    notifyListeners();
  }

  Future<bool> _run(
    Future<void> Function() action, {
    bool passwordChange = false,
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      _currentUser = _repository.currentUser;
      return true;
    } catch (error) {
      _errorMessage = authErrorMessage(error, passwordChange: passwordChange);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
