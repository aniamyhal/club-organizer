import 'dart:typed_data';

import 'package:club_organizer/core/storage/storage_repository.dart';
import 'package:club_organizer/features/members/data/members_repository.dart';
import 'package:club_organizer/features/members/models/member.dart';
import 'package:club_organizer/features/materials/data/materials_repository.dart';
import 'package:club_organizer/features/materials/models/material_item.dart';
import 'package:club_organizer/features/schedule/data/meetings_repository.dart';
import 'package:club_organizer/features/schedule/models/meeting.dart';
import 'package:club_organizer/features/tasks/data/tasks_repository.dart';
import 'package:club_organizer/features/tasks/models/task_item.dart';

/// Спільні тестові дані, що повторюють колишні моки.
List<Member> seedMembers() => const [
  Member(
    id: 'member-1',
    firstName: 'Марія',
    lastName: 'Коваль',
    email: 'maria.koval@example.com',
    phone: '+380 67 321 45 67',
  ),
  Member(
    id: 'member-2',
    firstName: 'Олексій',
    lastName: 'Бойко',
    email: 'oleksii.boiko@example.com',
    phone: '+380 50 234 56 78',
  ),
  Member(
    id: 'member-3',
    firstName: 'Ірина',
    lastName: 'Лисенко',
    email: 'iryna.lysenko@example.com',
    phone: '+380 63 456 78 90',
  ),
  Member(
    id: 'member-4',
    firstName: 'Данило',
    lastName: 'Шевчук',
    email: 'danylo.shevchuk@example.com',
    phone: '+380 93 567 89 01',
  ),
  Member(
    id: 'member-5',
    firstName: 'Наталія',
    lastName: 'Савчук',
    email: 'nataliia.savchuk@example.com',
    phone: '+380 97 678 90 12',
  ),
  Member(
    id: 'member-6',
    firstName: 'Андрій',
    lastName: 'Петренко',
    email: 'andrii.petrenko@example.com',
    phone: '+380 66 789 01 23',
  ),
  Member(
    id: 'member-7',
    firstName: 'Юлія',
    lastName: 'Ткаченко',
    email: 'yuliia.tkachenko@example.com',
    phone: '+380 99 890 12 34',
  ),
];

List<TaskItem> seedTasks() => const [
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

class InMemoryMeetingsRepository implements MeetingsRepository {
  InMemoryMeetingsRepository([List<Meeting>? seed]) : _items = [...?seed];

  final List<Meeting> _items;
  int _counter = 0;

  @override
  Future<List<Meeting>> getAll() async => List.unmodifiable(_items);

  @override
  Stream<List<Meeting>> watchAll() async* {
    yield List.unmodifiable(_items);
  }

  @override
  Future<Meeting> add(Meeting meeting) async {
    final created = meeting.copyWith(
      id: meeting.id.isEmpty ? 'meeting-${++_counter}' : meeting.id,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<void> update(Meeting meeting) async {
    final index = _items.indexWhere((item) => item.id == meeting.id);
    if (index >= 0) _items[index] = meeting;
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
  }
}

class InMemoryMembersRepository implements MembersRepository {
  InMemoryMembersRepository([List<Member>? seed]) : _items = [...?seed];

  final List<Member> _items;
  int _counter = 0;

  @override
  Future<List<Member>> getAll() async => List.unmodifiable(_items);

  @override
  Stream<List<Member>> watchAll() async* {
    yield List.unmodifiable(_items);
  }

  @override
  Future<Member> add(Member member) async {
    await _ensureUnique(member.email);
    final created = member.copyWith(
      id: member.id.isEmpty ? 'member-${++_counter}' : member.id,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<void> update(Member member) async {
    await _ensureUnique(member.email, excludeId: member.id);
    final index = _items.indexWhere((item) => item.id == member.id);
    if (index >= 0) _items[index] = member;
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
  }

  Future<void> _ensureUnique(String email, {String? excludeId}) async {
    final normalized = email.trim().toLowerCase();
    final taken = _items.any(
      (item) => item.id != excludeId && item.email.toLowerCase() == normalized,
    );
    if (taken) throw DuplicateEmailException(normalized);
  }
}

class InMemoryTasksRepository implements TasksRepository {
  InMemoryTasksRepository([List<TaskItem>? seed]) : _items = [...?seed];

  final List<TaskItem> _items;
  int _counter = 0;

  @override
  Future<List<TaskItem>> getAll() async => List.unmodifiable(_items);

  @override
  Stream<List<TaskItem>> watchAll() async* {
    yield List.unmodifiable(_items);
  }

  @override
  Future<TaskItem> add(TaskItem task) async {
    final created = task.copyWith(
      id: task.id.isEmpty ? 'task-${++_counter}' : task.id,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<void> update(TaskItem task) async {
    final index = _items.indexWhere((item) => item.id == task.id);
    if (index >= 0) _items[index] = task;
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> clearAssignee(String memberId) async {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].assigneeId == memberId) {
        _items[i] = _items[i].copyWith(clearAssignee: true);
      }
    }
  }
}

class InMemoryMaterialsRepository implements MaterialsRepository {
  InMemoryMaterialsRepository([List<MaterialItem>? seed]) : _items = [...?seed];

  final List<MaterialItem> _items;
  int _counter = 0;

  @override
  Future<List<MaterialItem>> getAll() async => List.unmodifiable(_items);

  @override
  Future<List<MaterialItem>> getByMeetingId(String meetingId) async {
    return _items.where((material) => material.meetingId == meetingId).toList();
  }

  @override
  String createId() => 'material-${++_counter}';

  @override
  Future<MaterialItem> add(MaterialItem material) async {
    final created = material.copyWith(
      id: material.id.isEmpty ? createId() : material.id,
    );
    _items.removeWhere((item) => item.id == created.id);
    _items.add(created);
    return created;
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> deleteByMeetingId(String meetingId) async {
    _items.removeWhere((material) => material.meetingId == meetingId);
  }
}

/// Фейкове сховище файлів для тестів.
class FakeStorageRepository implements StorageRepository {
  final Map<String, Uint8List> files = {};
  final List<String> deletedPaths = [];
  int uploadCount = 0;

  @override
  Future<String> uploadBytes(
    String path,
    Uint8List bytes,
    String contentType,
  ) async {
    uploadCount++;
    files[path] = bytes;
    return publicUrl(path);
  }

  @override
  Future<void> delete(String path) async {
    deletedPaths.add(path);
    files.remove(path);
  }

  @override
  Future<void> deleteMany(Iterable<String> paths) async {
    for (final path in paths) {
      await delete(path);
    }
  }

  @override
  String? pathFromPublicUrl(String url) {
    const marker = '/storage/v1/object/public/club-organizer/';
    final index = url.indexOf(marker);
    if (index < 0) return null;
    return url.substring(index + marker.length);
  }

  static String publicUrl(String path) =>
      'https://example.supabase.co/storage/v1/object/public/'
      'club-organizer/$path';
}
