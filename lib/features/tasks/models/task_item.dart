enum TaskStatus { todo, inProgress, done }

extension TaskStatusLabel on TaskStatus {
  String get ukrainianName => switch (this) {
    TaskStatus.todo => 'Нове',
    TaskStatus.inProgress => 'У процесі',
    TaskStatus.done => 'Виконано',
  };
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.description,
    required this.assigneeId,
    required this.assigneeName,
    required this.status,
  });

  final String id;
  final String title;
  final String description;
  final String? assigneeId;
  final String? assigneeName;
  final TaskStatus status;

  /// Дані документа без `id`. Статус зберігається як `todo/inProgress/done`.
  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'description': description.trim(),
      'assigneeId': assigneeId,
      'assigneeName': assigneeName,
      'status': status.name,
    };
  }

  /// Відновлює модель із документа Firestore, де `id` — це `doc.id`.
  factory TaskItem.fromMap(String id, Map<String, dynamic> map) {
    return TaskItem(
      id: id,
      title: (map['title'] as String?)?.trim() ?? '',
      description: (map['description'] as String?)?.trim() ?? '',
      assigneeId: map['assigneeId'] as String?,
      assigneeName: map['assigneeName'] as String?,
      status: _statusFromName(map['status']),
    );
  }

  static TaskStatus _statusFromName(Object? value) {
    for (final status in TaskStatus.values) {
      if (status.name == value) return status;
    }
    return TaskStatus.todo;
  }

  TaskItem copyWith({
    String? id,
    String? title,
    String? description,
    String? assigneeId,
    String? assigneeName,
    TaskStatus? status,
    bool clearAssignee = false,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      assigneeId: clearAssignee ? null : assigneeId ?? this.assigneeId,
      assigneeName: clearAssignee ? null : assigneeName ?? this.assigneeName,
      status: status ?? this.status,
    );
  }
}
