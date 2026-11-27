import 'package:flutter/foundation.dart';

import '../models/task_item.dart';

class TasksProvider extends ChangeNotifier {
  List<TaskItem> _tasks = [];
  bool isLoading = false;
  bool _isLoaded = false;
  TaskStatus? selectedStatus;

  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  bool get isLoaded => _isLoaded;

  List<TaskItem> get visibleItems => selectedStatus == null
      ? List.unmodifiable(_tasks)
      : List.unmodifiable(
          _tasks.where((task) => task.status == selectedStatus),
        );

  List<TaskItem> get openItems =>
      List.unmodifiable(_tasks.where((task) => task.status != TaskStatus.done));

  Future<void> load() async {
    if (_isLoaded || isLoading) return;
    isLoading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 500));

    _tasks = const [
      TaskItem(
        id: 'task-1',
        title: 'Підготувати ескіз осінньої композиції',
        description: 'Створити ескіз композиції з природними мотивами.',
        assigneeId: 'member-1',
        assigneeName: 'Марія Коваль',
        status: TaskStatus.todo,
      ),
      TaskItem(
        id: 'task-2',
        title: 'Зібрати референси для керамічної серії',
        description: 'Підібрати приклади форм, фактур і кольорів.',
        assigneeId: 'member-2',
        assigneeName: 'Олексій Бойко',
        status: TaskStatus.inProgress,
      ),
      TaskItem(
        id: 'task-3',
        title: 'Завершити розпис декоративної тарілки',
        description: 'Завершити розпис і підготувати виріб до випалу.',
        assigneeId: 'member-3',
        assigneeName: 'Ірина Лисенко',
        status: TaskStatus.inProgress,
      ),
      TaskItem(
        id: 'task-4',
        title: 'Завантажити фото готової роботи',
        description: 'Додати фото виробу до матеріалів гуртка.',
        assigneeId: 'member-4',
        assigneeName: 'Данило Шевчук',
        status: TaskStatus.done,
      ),
      TaskItem(
        id: 'task-5',
        title: 'Скласти список матеріалів для майстер-класу',
        description: 'Перевірити наявність глини, ангобів та інструментів.',
        assigneeId: 'member-5',
        assigneeName: 'Наталія Савчук',
        status: TaskStatus.todo,
      ),
      TaskItem(
        id: 'task-6',
        title: 'Підготувати роботи до осінньої виставки',
        description: 'Відібрати завершені роботи для експозиції.',
        assigneeId: null,
        assigneeName: null,
        status: TaskStatus.todo,
      ),
    ];
    _isLoaded = true;
    isLoading = false;
    notifyListeners();
  }

  void setStatusFilter(TaskStatus? status) {
    selectedStatus = status;
    notifyListeners();
  }

  void add(TaskItem task) {
    _tasks = [..._tasks, task];
    notifyListeners();
  }

  void update(TaskItem task) {
    _tasks = [
      for (final item in _tasks)
        if (item.id == task.id) task else item,
    ];
    notifyListeners();
  }

  void remove(String id) {
    _tasks = _tasks.where((task) => task.id != id).toList();
    notifyListeners();
  }

  void clearAssignee(String memberId) {
    final hasAssignedTasks = _tasks.any((task) => task.assigneeId == memberId);
    if (!hasAssignedTasks) return;
    _tasks = [
      for (final task in _tasks)
        if (task.assigneeId == memberId)
          task.copyWith(clearAssignee: true)
        else
          task,
    ];
    notifyListeners();
  }
}
