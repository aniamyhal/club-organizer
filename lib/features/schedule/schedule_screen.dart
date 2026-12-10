import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/uk_date.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/page_body.dart';
import '../materials/providers/materials_provider.dart';
import 'meeting_form_dialog.dart';
import 'models/meeting.dart';
import 'providers/meetings_provider.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<MeetingsProvider>();
      if (!provider.isLoaded && !provider.isLoading) provider.load();
    });
  }

  Future<void> _openForm({Meeting? meeting}) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => MeetingFormDialog(meeting: meeting),
    );
  }

  Future<void> _confirmDelete(Meeting meeting) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Видалити зустріч?'),
        content: Text(
          'Зустріч «${meeting.title}, ${meeting.date.day} '
          '${ukMonthsGenitive[meeting.date.month - 1]}» буде видалена разом '
          'із прив\'язаними матеріалами. Цю дію не можна скасувати.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final materials = context.read<MaterialsProvider>();
    final materialsRemoved = await materials.removeByMeetingId(meeting.id);
    if (!mounted) return;
    if (!materialsRemoved) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              materials.errorMessage ??
                  'Не вдалося видалити матеріали зустрічі',
            ),
          ),
        );
      return;
    }

    final provider = context.read<MeetingsProvider>();
    final success = await provider.remove(meeting.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Зустріч видалено'
                : provider.errorMessage ?? 'Не вдалося видалити зустріч',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Consumer<MeetingsProvider>(
                builder: (context, provider, child) => Wrap(
                  spacing: 8,
                  children: [
                    _MeetingFilterChip(
                      label: 'Усі',
                      filter: MeetingFilter.all,
                      selected: provider.filter == MeetingFilter.all,
                      onSelected: provider.setFilter,
                    ),
                    _MeetingFilterChip(
                      label: 'Майбутні',
                      filter: MeetingFilter.upcoming,
                      selected: provider.filter == MeetingFilter.upcoming,
                      onSelected: provider.setFilter,
                    ),
                    _MeetingFilterChip(
                      label: 'Минулі',
                      filter: MeetingFilter.past,
                      selected: provider.filter == MeetingFilter.past,
                      onSelected: provider.setFilter,
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Нова зустріч'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Consumer<MeetingsProvider>(
            builder: (context, provider, child) {
              if (provider.isLoading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (provider.errorMessage != null) {
                return ErrorState(
                  message: provider.errorMessage!,
                  onRetry: () => provider.load(force: true),
                );
              }

              final meetings = provider.visibleItems;
              if (meetings.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    children: [
                      const Text('Зустрічей немає'),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _openForm(),
                        icon: const Icon(Icons.add),
                        label: const Text('Нова зустріч'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: meetings.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MeetingCard(
                    meeting: meetings[index],
                    onEdit: () => _openForm(meeting: meetings[index]),
                    onDelete: () => _confirmDelete(meetings[index]),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MeetingFilterChip extends StatelessWidget {
  const _MeetingFilterChip({
    required this.label,
    required this.filter,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final MeetingFilter filter;
  final bool selected;
  final ValueChanged<MeetingFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: true,
      onSelected: (_) => onSelected(filter),
    );
  }
}

class _MeetingCard extends StatelessWidget {
  const _MeetingCard({
    required this.meeting,
    required this.onEdit,
    required this.onDelete,
  });

  final Meeting meeting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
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
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meeting.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _MeetingInfo(
                      icon: Icons.access_time,
                      label:
                          '${formatTime(meeting.start)}–${formatTime(meeting.end)}',
                    ),
                    _MeetingInfo(
                      icon: Icons.location_on_outlined,
                      label: meeting.place,
                    ),
                    _MeetingInfo(
                      icon: Icons.people_outline,
                      label: '${meeting.participants} учасників',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Редагувати',
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Видалити',
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MeetingInfo extends StatelessWidget {
  const _MeetingInfo({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}
