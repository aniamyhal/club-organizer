import 'package:flutter/material.dart';

import '../../../core/utils/firestore_error.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/meetings_repository.dart';
import '../models/meeting.dart';

enum MeetingFilter { all, upcoming, past }

class MeetingsProvider extends ChangeNotifier {
  MeetingsProvider({required this.repository, this.auth}) {
    _wasAuthenticated = auth?.isAuthenticated ?? true;
    auth?.addListener(_handleAuthChanged);
  }

  final MeetingsRepository repository;
  final AuthProvider? auth;

  List<Meeting> _meetings = [];
  bool isLoading = false;
  bool isSaving = false;
  bool _isLoaded = false;
  bool _wasAuthenticated = true;
  String? _errorMessage;
  MeetingFilter filter = MeetingFilter.upcoming;

  bool get isLoaded => _isLoaded;
  String? get errorMessage => _errorMessage;

  List<Meeting> get allItems => List.unmodifiable(_meetings);

  List<Meeting> get upcomingItems {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = _meetings.where((meeting) {
      final date = DateTime(
        meeting.date.year,
        meeting.date.month,
        meeting.date.day,
      );
      return !date.isBefore(today);
    }).toList()..sort(_compareMeetings);
    return List.unmodifiable(items);
  }

  List<Meeting> get visibleItems {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = _meetings.where((meeting) {
      final date = DateTime(
        meeting.date.year,
        meeting.date.month,
        meeting.date.day,
      );
      return switch (filter) {
        MeetingFilter.all => true,
        MeetingFilter.upcoming => !date.isBefore(today),
        MeetingFilter.past => date.isBefore(today),
      };
    }).toList()..sort(_compareMeetings);
    return List.unmodifiable(items);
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
      _meetings = await repository.getAll();
      _isLoaded = true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> add(Meeting meeting) async {
    if (isSaving) return false;
    isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await repository.add(meeting);
      _meetings = [..._meetings, created];
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> update(Meeting meeting) {
    return _run(() async {
      await repository.update(meeting);
      _meetings = [
        for (final item in _meetings)
          if (item.id == meeting.id) meeting else item,
      ];
    });
  }

  Future<bool> remove(String id) {
    return _run(() async {
      await repository.delete(id);
      _meetings = _meetings.where((meeting) => meeting.id != id).toList();
    });
  }

  void setFilter(MeetingFilter value) {
    if (filter == value) return;
    filter = value;
    notifyListeners();
  }

  /// Очищає дані після виходу з облікового запису (FR-06).
  void clear() {
    _meetings = [];
    _isLoaded = false;
    isLoading = false;
    isSaving = false;
    _errorMessage = null;
    filter = MeetingFilter.upcoming;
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

  Future<bool> _run(Future<void> Function() action) async {
    if (isSaving) return false;
    isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  int _compareMeetings(Meeting a, Meeting b) {
    final byDate = DateTime(
      a.date.year,
      a.date.month,
      a.date.day,
    ).compareTo(DateTime(b.date.year, b.date.month, b.date.day));
    if (byDate != 0) return byDate;
    return (a.start.hour * 60 + a.start.minute).compareTo(
      b.start.hour * 60 + b.start.minute,
    );
  }

  @override
  void dispose() {
    auth?.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
