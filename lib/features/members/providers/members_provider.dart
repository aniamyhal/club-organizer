import 'package:flutter/foundation.dart';

import '../../../core/utils/firestore_error.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/members_repository.dart';
import '../models/member.dart';

class MembersProvider extends ChangeNotifier {
  MembersProvider({required this.repository, this.auth}) {
    _wasAuthenticated = auth?.isAuthenticated ?? true;
    auth?.addListener(_handleAuthChanged);
  }

  final MembersRepository repository;
  final AuthProvider? auth;

  List<Member> _members = [];
  bool isLoading = false;
  bool isSaving = false;
  bool _isLoaded = false;
  bool _wasAuthenticated = true;
  String? _errorMessage;
  String searchQuery = '';

  List<Member> get members => List.unmodifiable(_members);
  bool get isLoaded => _isLoaded;
  String? get errorMessage => _errorMessage;

  List<Member> get visibleItems {
    final query = searchQuery.trim().toLowerCase();
    final items =
        _members.where((member) {
          return query.isEmpty ||
              member.fullName.toLowerCase().contains(query) ||
              member.email.toLowerCase().contains(query);
        }).toList()..sort((a, b) {
          final byLastName = a.lastName.toLowerCase().compareTo(
            b.lastName.toLowerCase(),
          );
          if (byLastName != 0) return byLastName;
          return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
        });
    return items;
  }

  Future<void> load({bool force = false}) async {
    if (isLoading) return;
    if (_isLoaded && !force) return;
    if (auth?.isAuthenticated == false) {
      clear();
      return;
    }

    isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _members = await repository.getAll();
      _isLoaded = true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  Future<bool> add(Member member) async {
    if (isSaving) return false;
    isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await repository.add(member);
      _members = [..._members, created];
      return true;
    } catch (error) {
      _errorMessage = _message(error);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> update(Member member) {
    return _run(() async {
      await repository.update(member);
      _members = [
        for (final item in _members)
          if (item.id == member.id) member else item,
      ];
    });
  }

  Future<bool> remove(String id) {
    return _run(() async {
      await repository.delete(id);
      _members = _members.where((member) => member.id != id).toList();
    });
  }

  /// Локальна перевірка для валідатора форми. Остаточну перевірку
  /// унікальності виконує репозиторій перед записом.
  bool isEmailTaken(String email, {String? excludeId}) {
    final normalizedEmail = email.trim().toLowerCase();
    return _members.any(
      (member) =>
          member.id != excludeId &&
          member.email.trim().toLowerCase() == normalizedEmail,
    );
  }

  /// Очищає дані після виходу з облікового запису (FR-06).
  void clear() {
    _members = [];
    _isLoaded = false;
    isLoading = false;
    isSaving = false;
    _errorMessage = null;
    searchQuery = '';
    notifyListeners();
  }

  void _handleAuthChanged() {
    final signedIn = auth?.isAuthenticated ?? false;
    if (signedIn && !_wasAuthenticated) {
      _wasAuthenticated = true;
      load(force: true);
    } else if (!signedIn && _wasAuthenticated) {
      _wasAuthenticated = false;
      clear();
    }
  }

  String _message(Object error) {
    if (error is DuplicateEmailException) {
      return 'Учасник із такою поштою вже існує';
    }
    return firestoreErrorMessage(error);
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (isSaving) return false;
    isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (error) {
      _errorMessage = _message(error);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    auth?.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
