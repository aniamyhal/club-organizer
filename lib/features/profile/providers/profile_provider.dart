import 'package:flutter/foundation.dart';

import '../../auth/auth_form_utils.dart';
import '../../auth/data/user_display.dart';
import '../../auth/providers/auth_provider.dart';

/// Стан профілю користувача.
///
/// Читає та оновлює ім'я, прізвище, email і фото через [AuthRepository],
/// а також змінює пароль. Після успішних змін повідомляє слухачів, щоб
/// реактивно оновлювалися [ProfileScreen] та ініціали в `AppShell`.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._authProvider) {
    _authProvider.addListener(_handleAuthChanged);
  }

  final AuthProvider _authProvider;

  bool _isSaving = false;
  String? _emailOverride;
  String? _errorMessage;

  UserDisplay get display {
    final base = _authProvider.display;
    return _emailOverride == null
        ? base
        : base.copyWith(email: _emailOverride!);
  }

  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<bool> saveProfile({
    required String firstName,
    required String lastName,
    required String email,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final normalizedEmail = email.trim();
      await _authProvider.repository.updateProfile(
        firstName: firstName,
        lastName: lastName,
        email: normalizedEmail,
      );
      _syncEmailOverride(normalizedEmail);
      _authProvider.refresh();
      return true;
    } catch (error) {
      _errorMessage = authErrorMessage(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updatePhotoUrl(String? url) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authProvider.repository.updatePhotoUrl(url);
      _authProvider.refresh();
      return true;
    } catch (error) {
      _errorMessage = authErrorMessage(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authProvider.repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return true;
    } catch (error) {
      _errorMessage = authErrorMessage(error, passwordChange: true);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void _syncEmailOverride(String newEmail) {
    final currentEmail = (_authProvider.currentUser?.email ?? '').trim();
    _emailOverride =
        newEmail.isEmpty || newEmail.toLowerCase() == currentEmail.toLowerCase()
        ? null
        : newEmail;
  }

  void _handleAuthChanged() {
    final currentEmail = _authProvider.currentUser?.email?.trim();
    if (currentEmail == null) {
      _emailOverride = null;
    } else if (_emailOverride != null &&
        currentEmail.toLowerCase() == _emailOverride!.toLowerCase()) {
      _emailOverride = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
