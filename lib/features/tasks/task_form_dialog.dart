import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../members/models/member.dart';
import '../members/providers/members_provider.dart';
import 'models/task_item.dart';
import 'providers/tasks_provider.dart';

class TaskFormDialog extends StatefulWidget {
  const TaskFormDialog({super.key, this.task});

  final TaskItem? task;

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late String? _assigneeId;
  late TaskStatus _status;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _isSaving = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.task?.description ?? '',
    );
    _assigneeId = widget.task?.assigneeId;
    _status = widget.task?.status ?? TaskStatus.todo;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save(List<Member> members) async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final assignee = _assigneeId == null
        ? null
        : members.where((member) => member.id == _assigneeId).firstOrNull;
    final task = TaskItem(
      id: widget.task?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      assigneeId: assignee?.id,
      assigneeName: assignee?.fullName,
      status: _status,
    );
    final provider = context.read<TasksProvider>();
    setState(() => _isSaving = true);
    final success = _isEditing
        ? await provider.update(task)
        : await provider.add(task);
    if (!mounted) return;
    if (!success) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              provider.errorMessage ?? 'Не вдалося зберегти завдання',
            ),
          ),
        );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Завдання збережено')));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _isEditing;
    final members = context.watch<MembersProvider>().members;
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
      contentPadding: const EdgeInsets.all(24),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      actionsAlignment: MainAxisAlignment.end,
      title: Row(
        children: [
          Expanded(
            child: Text(
              isEditing ? 'Редагування завдання' : 'Нове завдання',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: 'Закрити',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  label: 'Назва',
                  controller: _titleController,
                  autovalidateMode: _autovalidateMode,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Введіть назву завдання'
                      : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Опис',
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _assigneeId ?? '',
                  isExpanded: true,
                  itemHeight: 48,
                  menuMaxHeight: 240,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.muted,
                  ),
                  autovalidateMode: _autovalidateMode,
                  decoration: const InputDecoration(
                    labelText: 'Виконавець',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text(
                        'Без виконавця',
                        style: TextStyle(color: AppColors.text, fontSize: 14),
                      ),
                    ),
                    for (final member in members)
                      DropdownMenuItem(
                        value: member.id,
                        child: Text(
                          member.fullName,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(
                    () => _assigneeId = value == null || value.isEmpty
                        ? null
                        : value,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<TaskStatus>(
                  initialValue: _status,
                  isExpanded: true,
                  itemHeight: 48,
                  menuMaxHeight: 240,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.muted,
                  ),
                  autovalidateMode: _autovalidateMode,
                  decoration: const InputDecoration(
                    labelText: 'Статус',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                  ),
                  items: [
                    for (final status in TaskStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(
                          status.ukrainianName,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _status = value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          child: const Text('Скасувати'),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 128,
          child: PrimaryButton(
            label: 'Зберегти',
            onPressed: () => _save(members),
            isLoading: _isSaving,
          ),
        ),
      ],
    );
  }
}
