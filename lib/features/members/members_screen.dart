import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/page_body.dart';
import 'member_form_dialog.dart';
import 'models/member.dart';
import 'providers/members_provider.dart';
import '../tasks/providers/tasks_provider.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<MembersProvider>();
      if (!provider.isLoaded && !provider.isLoading) provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm({Member? member}) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => MemberFormDialog(member: member),
    );
  }

  Future<void> _confirmDelete(Member member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.progressBadge,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.danger),
        ),
        title: const Text('Видалити учасника?'),
        content: Text(
          'Учасника «${member.fullName}» буде видалено. '
          'Усі призначені їй завдання втратять виконавця. '
          'Цю дію не можна скасувати.',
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
    final membersProvider = context.read<MembersProvider>();
    final tasksProvider = context.read<TasksProvider>();
    final success = await membersProvider.remove(member.id);
    if (!mounted) return;
    if (success) {
      tasksProvider.clearAssigneeLocally(member.id);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Учасника видалено'
                : membersProvider.errorMessage ??
                      'Не вдалося видалити учасника',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final searchWidth = constraints.maxWidth < 380
              ? constraints.maxWidth
              : 340.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: searchWidth,
                    child: AppTextField(
                      label: 'Пошук за іменем або email',
                      controller: _searchController,
                      keyboardType: TextInputType.text,
                      suffixIcon: const Icon(Icons.search),
                      onChanged: context.read<MembersProvider>().setSearchQuery,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Додати учасника'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Consumer<MembersProvider>(
                builder: (context, provider, child) => Text(
                  'Усього учасників: ${provider.members.length}',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 16),
              Consumer<MembersProvider>(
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
                  if (provider.members.isEmpty) {
                    return _EmptyMembers(onAdd: () => _openForm());
                  }

                  final members = provider.visibleItems;
                  if (members.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: Text('Нічого не знайдено')),
                    );
                  }

                  final wide = constraints.maxWidth >= 650;
                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        if (wide) const _TableHeader(),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: members.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (context, index) => _MemberRow(
                            member: members[index],
                            index: index,
                            wide: wide,
                            onEdit: () => _openForm(member: members[index]),
                            onDelete: () => _confirmDelete(members[index]),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyMembers extends StatelessWidget {
  const _EmptyMembers({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Text('Учасників ще немає'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Додати учасника'),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.muted,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    );
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text('УЧАСНИК', style: style)),
          Expanded(flex: 4, child: Text('EMAIL', style: style)),
          Expanded(flex: 3, child: Text('ТЕЛЕФОН', style: style)),
          SizedBox(width: 80, child: Text('ДІЇ', style: style)),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.index,
    required this.wide,
    required this.onEdit,
    required this.onDelete,
  });

  static const _avatarColors = <Color>[
    Color(0xFFFFE0B2),
    Color(0xFFC8E6C9),
    Color(0xFFBBDEFB),
    Color(0xFFF8BBD0),
    Color(0xFFD1C4E9),
    Color(0xFFFFCDD2),
    Color(0xFFB2DFDB),
  ];

  final Member member;
  final int index;
  final bool wide;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: 20,
      backgroundColor: _avatarColors[index % _avatarColors.length],
      child: Text(
        member.initials,
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Редагувати',
          visualDensity: VisualDensity.compact,
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 19),
        ),
        IconButton(
          tooltip: 'Видалити',
          visualDensity: VisualDensity.compact,
          onPressed: onDelete,
          icon: const Icon(
            Icons.delete_outline,
            size: 19,
            color: AppColors.danger,
          ),
        ),
      ],
    );

    if (!wide) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            avatar,
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    member.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    member.phone,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 2),
            actions,
          ],
        ),
      );
    }

    return SizedBox(
      height: 68,
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Row(
              children: [
                avatar,
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    member.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              member.email,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              member.phone,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          SizedBox(width: 80, child: actions),
        ],
      ),
    );
  }
}
