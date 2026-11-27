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
