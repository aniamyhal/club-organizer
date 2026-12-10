import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/features/members/data/members_repository.dart';
import 'package:club_organizer/features/members/models/member.dart';
import 'package:club_organizer/features/schedule/models/meeting.dart';
import 'package:club_organizer/features/tasks/models/task_item.dart';

import 'fakes/in_memory_repositories.dart';

void main() {
  test('Meeting.toMap/fromMap зберігає Timestamp і час HH:mm без id', () {
    final meeting = Meeting(
      id: '',
      title: 'Гончарство',
      date: DateTime(2026, 5, 12),
      start: const TimeOfDay(hour: 9, minute: 5),
      end: const TimeOfDay(hour: 11, minute: 30),
      place: 'Майстерня 1',
      participants: 4,
      description: 'Опис',
    );

    final map = meeting.toMap();

    expect(map.containsKey('id'), isFalse);
    expect(map['date'], isA<Timestamp>());
    expect(map['start'], '09:05');
    expect(map['end'], '11:30');

    final restored = Meeting.fromMap('meeting-42', map);

    expect(restored.id, 'meeting-42');
    expect(restored.date, DateTime(2026, 5, 12));
    expect(restored.start, const TimeOfDay(hour: 9, minute: 5));
    expect(restored.participants, 4);
  });

  test('TaskItem зберігає статус рядком', () {
    final task = TaskItem(
      id: '',
      title: 'Завдання',
      description: '',
      assigneeId: null,
      assigneeName: null,
      status: TaskStatus.inProgress,
    );

    final map = task.toMap();

    expect(map['status'], 'inProgress');
    expect(map.containsKey('dueDate'), isFalse);

    final restored = TaskItem.fromMap('task-1', map);

    expect(restored.status, TaskStatus.inProgress);
  });

  test(
    'MembersRepository відхиляє дубль email незалежно від регістру',
    () async {
      final repository = InMemoryMembersRepository();

      await repository.add(
        const Member(
          id: '',
          firstName: 'Марія',
          lastName: 'Коваль',
          email: 'maria@example.com',
          phone: '+380 67 123 45 67',
        ),
      );

      await expectLater(
        repository.add(
          const Member(
            id: '',
            firstName: 'Інша',
            lastName: 'Особа',
            email: 'MARIA@example.com',
            phone: '+380 67 765 43 21',
          ),
        ),
        throwsA(isA<DuplicateEmailException>()),
      );
    },
  );

  test(
    'TasksRepository.clearAssignee знімає виконавця з усіх завдань',
    () async {
      final repository = InMemoryTasksRepository(seedTasks());

      await repository.clearAssignee('member-1');

      final tasks = await repository.getAll();
      expect(tasks.any((task) => task.assigneeId == 'member-1'), isFalse);
      expect(
        tasks.singleWhere((task) => task.id == 'task-1').assigneeName,
        isNull,
      );
    },
  );
}
