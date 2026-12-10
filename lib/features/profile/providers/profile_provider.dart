import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';

import '../../../core/storage/storage_repository.dart';
import '../../../core/utils/file_utils.dart';
import '../../../core/utils/firestore_error.dart';
import '../../../core/utils/storage_error.dart';
import '../../auth/auth_form_utils.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_display.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_repository.dart';
import '../models/user_profile.dart';

/// Стан профілю користувача.
///
/// Ім'я, прізвище, телефон і фото читає з `users/{uid}` через
/// [ProfileRepository]; `displayName` у Firebase Auth лишається запасним
/// джерелом імені. Пароль змінюється через [AuthRepository].
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(
    this._authProvider, {
    ProfileRepository? repository,
    StorageRepository? storage,
  }) : _repository = repository ?? ProfileRepository(),
       _storage = storage ?? SupabaseStorageRepository() {
    _authProvider.addListener(_handleAuthChanged);
    final uid = _authProvider.currentUser?.uid;
    if (uid != null) {
      _loadedUid = uid;
      _loadProfile(uid);
    }
  }

  final AuthProvider _authProvider;
  final ProfileRepository _repository;
  final StorageRepository _storage;

  UserProfile? _profile;
  String? _loadedUid;
  int _loadToken = 0;
  bool _isSaving = false;
  String? _emailOverride;
  String? _errorMessage;

  UserDisplay get display {
    final base = _authProvider.display;
    final profile = _profile;
    final firstName =
        profile != null &&
            (profile.firstName.isNotEmpty || profile.lastName.isNotEmpty)
        ? profile.firstName
        : base.firstName;
    final lastName =
        profile != null &&
            (profile.firstName.isNotEmpty || profile.lastName.isNotEmpty)
        ? profile.lastName
        : base.lastName;
    return UserDisplay.fromNames(
      firstName: firstName,
      lastName: lastName,
      email: _emailOverride ?? base.email,
      // Коли документ профілю вже існує, `photoUrl` з нього є єдиним
      // джерелом істини: `null` означає «фото немає». Старий URL з Auth
      // використовується лише до створення документа профілю.
      photoUrl: profile != null ? profile.photoUrl : base.photoUrl,
      phone: profile?.phone ?? '',
    );
  }

  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<bool> saveProfile({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final normalizedEmail = email.trim();
      final normalizedFirstName = firstName.trim();
      final normalizedLastName = lastName.trim();
      final normalizedPhone = phone.trim();
      final photoUrl = display.photoUrl;
      await _authProvider.repository.updateProfile(
        firstName: normalizedFirstName,
        lastName: normalizedLastName,
        email: normalizedEmail,
      );
      await _repository.save(
        firstName: normalizedFirstName,
        lastName: normalizedLastName,
        phone: normalizedPhone,
        photoUrl: photoUrl,
      );
      _profile = UserProfile(
        firstName: normalizedFirstName,
        lastName: normalizedLastName,
        phone: normalizedPhone,
        photoUrl: photoUrl,
      );
      _syncEmailOverride(normalizedEmail);
      _authProvider.refresh();
      return true;
    } catch (error) {
      _errorMessage = _message(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Створює документ профілю після реєстрації.
  Future<bool> createProfile({
    required String firstName,
    required String lastName,
    String? photoUrl,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final normalizedFirstName = firstName.trim();
      final normalizedLastName = lastName.trim();
      await _repository.save(
        firstName: normalizedFirstName,
        lastName: normalizedLastName,
        phone: '',
        photoUrl: photoUrl,
      );
      _loadToken++;
      _profile = UserProfile(
        firstName: normalizedFirstName,
        lastName: normalizedLastName,
        phone: '',
        photoUrl: photoUrl,
      );
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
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
      await _repository.savePhotoUrl(url);
      final normalizedUrl = url?.trim();
      _profile = _profile?.copyWith(
        photoUrl: normalizedUrl,
        clearPhoto: normalizedUrl == null || normalizedUrl.isEmpty,
      );
      _authProvider.refresh();
      return true;
    } catch (error) {
      _errorMessage = _message(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Завантажує нове фото в `users/{uid}/avatar` і зберігає URL.
  Future<bool> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    if (_isSaving) return false;

    final uid = _authProvider.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      _errorMessage = 'Користувач не автентифікований';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    String? uploadedPath;
    try {
      final safeName = sanitizeFileName(fileName, fallback: 'avatar');
      final uniqueName = '${DateTime.now().millisecondsSinceEpoch}_$safeName';
      final path = 'users/$uid/avatar/$uniqueName';
      final url = await _storage.uploadBytes(path, bytes, contentType);
      uploadedPath = path;

      final currentPhotoUrl =
          _profile?.photoUrl ?? _authProvider.display.photoUrl;
      final previousPath = _storagePath(currentPhotoUrl);
      await _authProvider.repository.updatePhotoUrl(url);
      await _repository.savePhotoUrl(url);
      _profile = _profile == null
          ? UserProfile(
              firstName: display.firstName,
              lastName: display.lastName,
              phone: display.phone,
              photoUrl: url,
            )
          : _profile!.copyWith(photoUrl: url);
      _authProvider.refresh();

      if (previousPath != null && previousPath != path) {
        try {
          await _storage.delete(previousPath);
        } catch (_) {
          // Старий файл міг бути вже видалений — не блокуємо оновлення.
        }
      }
      return true;
    } catch (error) {
      if (uploadedPath != null) {
        try {
          await _storage.delete(uploadedPath);
        } catch (_) {
          // Не залишаємо новий файл після невдалого оновлення профілю.
        }
      }
      _errorMessage = storageErrorMessage(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Видаляє файл аватара та очищає `photoUrl`; повертає ініціали.
  Future<bool> removeAvatar() async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final currentPhotoUrl =
          _profile?.photoUrl ?? _authProvider.display.photoUrl;
      // Зовнішній URL не належить Supabase — файл не видаляємо,
      // але посилання очищаємо в профілі та Auth.
      final path = _storagePath(currentPhotoUrl);
      if (path != null) await _storage.delete(path);
      await _authProvider.repository.updatePhotoUrl(null);
      await _repository.savePhotoUrl(null);
      _profile = _profile == null
          ? UserProfile(
              firstName: display.firstName,
              lastName: display.lastName,
              phone: display.phone,
              photoUrl: null,
            )
          : _profile!.copyWith(clearPhoto: true);
      _authProvider.refresh();
      return true;
    } catch (error) {
      _errorMessage = storageErrorMessage(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  String? _storagePath(String? photoUrl) {
    final url = photoUrl?.trim();
    if (url == null || url.isEmpty) return null;
    return _storage.pathFromPublicUrl(url);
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

  Future<void> _loadProfile(String uid) async {
    final token = ++_loadToken;
    try {
      var profile = await _repository.getProfile();
      if (_loadToken != token || _authProvider.currentUser?.uid != uid) return;

      if (profile == null) {
        final base = _authProvider.display;
        await _repository.save(
          firstName: base.firstName,
          lastName: base.lastName,
          phone: '',
          photoUrl: base.photoUrl,
        );
        if (_loadToken != token || _authProvider.currentUser?.uid != uid) {
          return;
        }
        profile = UserProfile(
          firstName: base.firstName,
          lastName: base.lastName,
          phone: '',
          photoUrl: base.photoUrl,
        );
      }

      _profile = profile;
    } catch (_) {
      // Firestore може бути недоступним — тоді displayName з Firebase Auth
      // лишається запасним варіантом.
      if (_loadToken != token) return;
    }
    notifyListeners();
  }

  void _syncEmailOverride(String newEmail) {
    final currentEmail = (_authProvider.currentUser?.email ?? '').trim();
    _emailOverride =
        newEmail.isEmpty || newEmail.toLowerCase() == currentEmail.toLowerCase()
        ? null
        : newEmail;
  }

  String _message(Object error) {
    if (error is FirebaseAuthException || error is AuthException) {
      return authErrorMessage(error);
    }
    return firestoreErrorMessage(error);
  }

  void _handleAuthChanged() {
    final currentEmail = _authProvider.currentUser?.email?.trim();
    if (currentEmail == null) {
      _emailOverride = null;
    } else if (_emailOverride != null &&
        currentEmail.toLowerCase() == _emailOverride!.toLowerCase()) {
      _emailOverride = null;
    }

    final uid = _authProvider.currentUser?.uid;
    if (uid != _loadedUid) {
      _loadedUid = uid;
      if (uid == null) {
        _loadToken++;
        _profile = null;
      } else {
        _loadProfile(uid);
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
