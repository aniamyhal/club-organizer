import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/uk_date.dart';
import '../../core/widgets/page_body.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../materials/providers/materials_provider.dart';
import '../materials/upload_material_dialog.dart';
import '../members/member_form_dialog.dart';
import '../members/providers/members_provider.dart';
import '../schedule/meeting_form_dialog.dart';
import '../schedule/models/meeting.dart';
import '../schedule/providers/meetings_provider.dart';
import '../tasks/models/task_item.dart';
import '../tasks/providers/tasks_provider.dart';
import '../tasks/task_form_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final meetings = context.read<MeetingsProvider>();
      final members = context.read<MembersProvider>();
      final tasks = context.read<TasksProvider>();
      final materials = context.read<MaterialsProvider>();

      if (!meetings.isLoading && meetings.allItems.isEmpty) meetings.load();
      if (!members.isLoading && members.members.isEmpty) members.load();
      if (!tasks.isLoading && tasks.tasks.isEmpty) tasks.load();
      if (!materials.isLoading && materials.materials.isEmpty) materials.load();
    });
  }

  Future<void> _showForm(Widget dialog) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => dialog,
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetingsProvider = context.watch<MeetingsProvider>();
    final membersProvider = context.watch<MembersProvider>();
    final tasksProvider = context.watch<TasksProvider>();

    final upcomingMeetings = meetingsProvider.upcomingItems;
    final openTasks = tasksProvider.openItems;
    final nextMeeting = upcomingMeetings.firstOrNull;

    return PageBody(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 800;
          final nextMeetingCard = _NextMeetingCard(
            meeting: nextMeeting,
            onOpenSchedule: () => context.go('/schedule'),
            onOpenMembers: () => context.go('/members'),
            onAddMeeting: () => _showForm(const MeetingFormDialog()),
          );
          final metricCards = _MetricCards(
            membersCount: membersProvider.members.length,
            openTasksCount: openTasks.length,
            onOpenMembers: () => context.go('/members'),
            onOpenTasks: () => context.go('/tasks'),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (narrow)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    nextMeetingCard,
                    const SizedBox(height: 16),
                    metricCards,
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: nextMeetingCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: metricCards),
                  ],
                ),
              const SizedBox(height: 16),
              _QuickActions(
                onNewMeeting: () => _showForm(const MeetingFormDialog()),
                onNewMember: () => _showForm(const MemberFormDialog()),
                onNewTask: () => _showForm(const TaskFormDialog()),
                onUploadMaterial: () => _showForm(const UploadMaterialDialog()),
              ),
              const SizedBox(height: 16),
              if (narrow)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MeetingList(
                      meetings: upcomingMeetings.take(3).toList(),
                      total: upcomingMeetings.length,
                      onAdd: () => _showForm(const MeetingFormDialog()),
                    ),
                    const SizedBox(height: 20),
                    _TaskList(
                      tasks: openTasks.take(3).toList(),
                      total: openTasks.length,
                      onAdd: () => _showForm(const TaskFormDialog()),
                    ),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _MeetingList(
                        meetings: upcomingMeetings.take(3).toList(),
                        total: upcomingMeetings.length,
                        onAdd: () => _showForm(const MeetingFormDialog()),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _TaskList(
                        tasks: openTasks.take(3).toList(),
                        total: openTasks.length,
                        onAdd: () => _showForm(const TaskFormDialog()),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NextMeetingCard extends StatelessWidget {
  const _NextMeetingCard({
    required this.meeting,
    required this.onOpenSchedule,
    required this.onOpenMembers,
    required this.onAddMeeting,
  });

  final Meeting? meeting;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenMembers;
  final VoidCallback onAddMeeting;

  @override
  Widget build(BuildContext context) {
    final current = meeting;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'НАЙБЛИЖЧА ЗУСТРІЧ',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          if (current == null) ...[
            const Text(
              'Запланованих зустрічей немає',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onAddMeeting,
              icon: const Icon(Icons.add),
              label: const Text('Нова зустріч'),
            ),
          ] else ...[
            Text(
              current.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _formatMeetingWhen(current),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(
              current.place,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: onOpenSchedule,
                  child: const Text('Відкрити'),
                ),
                OutlinedButton(
                  onPressed: onOpenMembers,
                  child: Text('Учасники (${current.participants})'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricCards extends StatelessWidget {
  const _MetricCards({
    required this.membersCount,
    required this.openTasksCount,
    required this.onOpenMembers,
    required this.onOpenTasks,
  });

  final int membersCount;
  final int openTasksCount;
  final VoidCallback onOpenMembers;
  final VoidCallback onOpenTasks;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MetricCard(
          number: '$membersCount',
          label: 'Учасників гуртка',
          icon: Icons.people_outline,
          onTap: onOpenMembers,
        ),
        const SizedBox(height: 16),
        _MetricCard(
          number: '$openTasksCount',
          label: 'Відкритих завдань',
          icon: Icons.task_alt_outlined,
          onTap: onOpenTasks,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.number,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String number;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      number,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onNewMeeting,
    required this.onNewMember,
    required this.onNewTask,
    required this.onUploadMaterial,
  });

  final VoidCallback onNewMeeting;
  final VoidCallback onNewMember;
  final VoidCallback onNewTask;
  final VoidCallback onUploadMaterial;

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, VoidCallback)>[
      (Icons.event_available_outlined, 'Нова зустріч', onNewMeeting),
      (Icons.person_add_alt_outlined, 'Новий учасник', onNewMember),
      (Icons.add_task, 'Нове завдання', onNewTask),
      (Icons.file_upload_outlined, 'Завантажити матеріал', onUploadMaterial),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final action in actions)
          OutlinedButton.icon(
            onPressed: action.$3,
            icon: const Icon(Icons.add, size: 18),
            label: Text(action.$2),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              side: BorderSide.none,
              foregroundColor: AppColors.primary,
            ),
          ),
      ],
    );
  }
}

class _MeetingList extends StatelessWidget {
  const _MeetingList({
    required this.meetings,
    required this.total,
    required this.onAdd,
  });

  final List<Meeting> meetings;
  final int total;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Найближчі зустрічі',
      trailing: Text(
        '$total заплановано',
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      child: meetings.isEmpty
          ? _EmptySection(
              message: 'Запланованих зустрічей немає',
              actionLabel: 'Додати зустріч',
              onAdd: onAdd,
            )
          : Column(
              children: [
                for (var index = 0; index < meetings.length; index++) ...[
                  if (index > 0) const SizedBox(height: 16),
                  _MeetingRow(meeting: meetings[index]),
                ],
              ],
            ),
    );
  }
}

class _MeetingRow extends StatelessWidget {
  const _MeetingRow({required this.meeting});

  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Text(
                meeting.date.day.toString().padLeft(2, '0'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(
                ukShortMonths[meeting.date.month - 1],
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meeting.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '${formatTime(meeting.start)}–${formatTime(meeting.end)} · '
                '${meeting.place}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.tasks,
    required this.total,
    required this.onAdd,
  });

  final List<TaskItem> tasks;
  final int total;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Завдання',
      trailing: Text(
        '$total відкритих',
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      child: tasks.isEmpty
          ? _EmptySection(
              message: 'Відкритих завдань немає',
              actionLabel: 'Додати завдання',
              onAdd: onAdd,
            )
          : Column(
              children: [
                for (var index = 0; index < tasks.length; index++) ...[
                  if (index > 0) const SizedBox(height: 18),
                  _TaskRow(task: tasks[index]),
                ],
              ],
            ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            task.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 8),
        StatusBadge(label: task.status.ukrainianName),
      ],
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({
    required this.message,
    required this.actionLabel,
    required this.onAdd,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add, size: 18),
          label: Text(actionLabel),
        ),
      ],
    );
  }
}

String _formatMeetingWhen(Meeting meeting) {
  final now = DateTime.now();
  final date = DateUtils.isSameDay(meeting.date, now)
      ? 'Сьогодні'
      : '${meeting.date.day} ${ukMonthsGenitive[meeting.date.month - 1]}';
  return '$date, ${formatTime(meeting.start)}–${formatTime(meeting.end)}';
}
