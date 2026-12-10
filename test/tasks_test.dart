import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:club_organizer/core/theme/app_theme.dart';
import 'package:club_organizer/features/members/members_screen.dart';
import 'package:club_organizer/features/members/providers/members_provider.dart';
import 'package:club_organizer/features/tasks/models/task_item.dart';
import 'package:club_organizer/features/tasks/providers/tasks_provider.dart';
import 'package:club_organizer/features/tasks/tasks_screen.dart';

import 'fakes/in_memory_repositories.dart';

void main() {
  group('TasksProvider', () {
    test('завантажує 6 завдань і фільтрує за статусом', () async {
      final provider = TasksProvider(
        repository: InMemoryTasksRepository(seedTasks()),
      );
      addTearDown(provider.dispose);

      await provider.load();

      expect(provider.tasks, hasLength(6));
      expect(provider.visibleItems, hasLength(6));

      provider.setStatusFilter(TaskStatus.todo);
      expect(provider.visibleItems, hasLength(3));
      expect(
        provider.visibleItems.every((task) => task.status == TaskStatus.todo),
        isTrue,
      );

      provider.setStatusFilter(TaskStatus.inProgress);
      expect(provider.visibleItems, hasLength(2));

      provider.setStatusFilter(TaskStatus.done);
      expect(provider.visibleItems, hasLength(1));

      provider.setStatusFilter(null);
      expect(provider.visibleItems, hasLength(6));
    });

    test('додає, оновлює та видаляє завдання', () async {
      final provider = TasksProvider(
        repository: InMemoryTasksRepository(seedTasks()),
      );
      addTearDown(provider.dispose);
      await provider.load();

      const task = TaskItem(
        id: 'task-test',
        title: 'Тестове завдання',
        description: '',
        assigneeId: 'member-1',
        assigneeName: 'Марія Коваль',
        status: TaskStatus.todo,
      );

      await provider.add(task);
      expect(provider.tasks, hasLength(7));

      await provider.update(task.copyWith(status: TaskStatus.done));
      expect(
        provider.tasks.singleWhere((item) => item.id == task.id).status,
        TaskStatus.done,
      );

      await provider.remove(task.id);
      expect(provider.tasks, hasLength(6));
      expect(provider.tasks.any((item) => item.id == task.id), isFalse);
    });

    test('clearAssignee знімає виконавця з усіх його завдань', () async {
      final provider = TasksProvider(
        repository: InMemoryTasksRepository(seedTasks()),
      );
      addTearDown(provider.dispose);
      await provider.load();

      await provider.clearAssignee('member-1');

      final task = provider.tasks.firstWhere((item) => item.id == 'task-1');
      expect(task.assigneeId, isNull);
      expect(task.assigneeName, isNull);
      expect(
        provider.tasks.any((item) => item.assigneeId == 'member-1'),
        isFalse,
      );
    });
  });

  testWidgets('екран завдань коректно відображається на ширині 360 px', (
    tester,
  ) async {
    final tasks = TasksProvider(
      repository: InMemoryTasksRepository(seedTasks()),
    );
    final members = MembersProvider(
      repository: InMemoryMembersRepository(seedMembers()),
    );
    addTearDown(tasks.dispose);
    addTearDown(members.dispose);

    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpTasksScreen(tester, tasks: tasks, members: members);

    expect(find.text('Усі'), findsOneWidget);
    expect(find.text('Нове'), findsWidgets);
    expect(find.text('У процесі'), findsWidgets);
    expect(find.text('Виконано'), findsWidgets);
    expect(find.text('Нове завдання'), findsOneWidget);
    expect(find.text('Виконавця не призначено'), findsOneWidget);

    await tasks.add(
      const TaskItem(
        id: 'task-long',
        title: 'Дуже довга назва завдання для перевірки перенесення рядків',
        description:
            'Дуже довгий опис завдання, який має коректно переноситися '
            'на вузькому екрані без переповнення рядка.',
        assigneeId: 'member-long',
        assigneeName: 'Олена Дуже-Довге-Прізвище',
        status: TaskStatus.inProgress,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Нове завдання'));
    await tester.pumpAndSettle();

    expect(find.text('Зберегти'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Закрити'));
    await tester.pumpAndSettle();
  });

  testWidgets('діалог завдання валідує назву та зберігає завдання', (
    tester,
  ) async {
    final tasks = TasksProvider(
      repository: InMemoryTasksRepository(seedTasks()),
    );
    final members = MembersProvider(
      repository: InMemoryMembersRepository(seedMembers()),
    );
    addTearDown(tasks.dispose);
    addTearDown(members.dispose);

    await _pumpTasksScreen(tester, tasks: tasks, members: members);

    await tester.tap(find.widgetWithText(FilledButton, 'Нове завдання'));
    await tester.pumpAndSettle();

    expect(find.text('Нове завдання'), findsNWidgets(2));
    expect(find.text('Назва'), findsOneWidget);
    expect(find.text('Опис'), findsOneWidget);
    expect(find.text('Виконавець'), findsOneWidget);
    expect(find.text('Статус'), findsOneWidget);
    expect(find.text('Введіть назву завдання'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Зберегти'));
    await tester.pumpAndSettle();

    expect(find.text('Введіть назву завдання'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Підготувати презентацію',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Зберегти'));
    await tester.pumpAndSettle();

    expect(tasks.tasks, hasLength(7));
    expect(find.text('Завдання збережено'), findsOneWidget);
    expect(find.text('Підготувати презентацію'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('видалення завдання показує діалог і повідомлення', (
    tester,
  ) async {
    final tasks = TasksProvider(
      repository: InMemoryTasksRepository(seedTasks()),
    );
    final members = MembersProvider(
      repository: InMemoryMembersRepository(seedMembers()),
    );
    addTearDown(tasks.dispose);
    addTearDown(members.dispose);

    await _pumpTasksScreen(tester, tasks: tasks, members: members);

    const expectedMessage =
        'Завдання «Підготувати ескіз осінньої композиції» буде видалено. '
        "Пов'язані з ним дані буде втрачено. Цю дію не можна скасувати.";

    await tester.tap(find.byTooltip('Видалити').first);
    await tester.pumpAndSettle();

    expect(find.text('Видалити завдання?'), findsOneWidget);
    expect(find.text(expectedMessage), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Видалити'));
    await tester.pumpAndSettle();

    expect(tasks.tasks, hasLength(5));
    expect(find.text('Завдання видалено'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('видалення учасника знімає його з виконавців завдань', (
    tester,
  ) async {
    final tasks = TasksProvider(
      repository: InMemoryTasksRepository(seedTasks()),
    );
    final members = MembersProvider(
      repository: InMemoryMembersRepository(seedMembers()),
    );
    addTearDown(tasks.dispose);
    addTearDown(members.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: tasks),
          ChangeNotifierProvider.value(value: members),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: MembersScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    await tasks.load();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    final member = members.visibleItems.first;
    final assignedTask = tasks.tasks.firstWhere(
      (task) => task.assigneeId == member.id,
    );

    await tester.tap(find.byTooltip('Видалити').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Видалити'));
    await tester.pumpAndSettle();

    expect(
      tasks.tasks.singleWhere((task) => task.id == assignedTask.id).assigneeId,
      isNull,
    );
    expect(
      tasks.tasks
          .singleWhere((task) => task.id == assignedTask.id)
          .assigneeName,
      isNull,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

Future<void> _pumpTasksScreen(
  WidgetTester tester, {
  required TasksProvider tasks,
  required MembersProvider members,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: tasks),
        ChangeNotifierProvider.value(value: members),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: TasksScreen()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}
