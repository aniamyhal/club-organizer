import 'package:flutter/foundation.dart';

import '../../../core/utils/firestore_error.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/tasks_repository.dart';
import '../models/task_item.dart';

class TasksProvider extends ChangeNotifier {
  TasksProvider({required this.repository, this.auth}) {
    _wasAuthenticated = auth?.isAuthenticated ?? true;
    auth?.addListener(_handleAuthChanged);
  }

  final TasksRepository repository;
  final AuthProvider? auth;

  List<TaskItem> _tasks = [];
  bool isLoading = false;
  bool isSaving = false;
  bool _isLoaded = false;
  bool _wasAuthenticated = true;
  String? _errorMessage;
  TaskStatus? selectedStatus;

  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  bool get isLoaded => _isLoaded;
  String? get errorMessage => _errorMessage;

  List<TaskItem> get visibleItems => selectedStatus == null
      ? List.unmodifiable(_tasks)
      : List.unmodifiable(
          _tasks.where((task) => task.status == selectedStatus),
        );

  List<TaskItem> get openItems =>
      List.unmodifiable(_tasks.where((task) => task.status != TaskStatus.done));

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
      _tasks = await repository.getAll();
      _isLoaded = true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setStatusFilter(TaskStatus? status) {
    selectedStatus = status;
    notifyListeners();
  }

  Future<bool> add(TaskItem task) async {
    if (isSaving) return false;
    isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await repository.add(task);
      _tasks = [..._tasks, created];
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> update(TaskItem task) {
    return _run(() async {
      await repository.update(task);
      _tasks = [
        for (final item in _tasks)
          if (item.id == task.id) task else item,
      ];
    });
  }

  Future<bool> remove(String id) {
    return _run(() async {
      await repository.delete(id);
      _tasks = _tasks.where((task) => task.id != id).toList();
    });
  }

  /// Знімає виконавця з усіх завдань учасника (у Firestore і локально).
  Future<bool> clearAssignee(String memberId) {
    return _run(() async {
      await repository.clearAssignee(memberId);
      clearAssigneeLocally(memberId);
    });
  }

  /// Синхронізує локальний список після видалення учасника, коли
  /// Firestore уже оновлено batch-записом у `MembersRepository.delete`.
  void clearAssigneeLocally(String memberId) {
    if (!_tasks.any((task) => task.assigneeId == memberId)) return;
    _tasks = [
      for (final task in _tasks)
        if (task.assigneeId == memberId)
          task.copyWith(clearAssignee: true)
        else
          task,
    ];
    notifyListeners();
  }

  /// Очищає дані після виходу з облікового запису (FR-06).
  void clear() {
    _tasks = [];
    _isLoaded = false;
    isLoading = false;
    isSaving = false;
    _errorMessage = null;
    selectedStatus = null;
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

  @override
  void dispose() {
    auth?.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
