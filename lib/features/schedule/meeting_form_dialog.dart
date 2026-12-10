import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/uk_date.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import 'models/meeting.dart';
import 'providers/meetings_provider.dart';

class MeetingFormDialog extends StatefulWidget {
  const MeetingFormDialog({super.key, this.meeting});

  final Meeting? meeting;

  @override
  State<MeetingFormDialog> createState() => _MeetingFormDialogState();
}

class _MeetingFormDialogState extends State<MeetingFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _dateController;
  late final TextEditingController _placeController;
  late final TextEditingController _descriptionController;
  late DateTime? _date;
  late TimeOfDay? _start;
  late TimeOfDay? _end;
  late int _participants;
  bool _submitted = false;
  bool _isSaving = false;

  AutovalidateMode get _fieldAutovalidateMode => _submitted
      ? AutovalidateMode.onUserInteraction
      : AutovalidateMode.disabled;

  List<TimeOfDay> get _timeOptions {
    final options = [
      for (var minute = 8 * 60; minute <= 22 * 60; minute += 15)
        TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    ];
    for (final current in [_start, _end]) {
      if (current != null &&
          !options.any(
            (time) =>
                time.hour == current.hour && time.minute == current.minute,
          )) {
        options.add(current);
      }
    }
    options.sort((a, b) {
      return (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute);
    });
    return options;
  }

  List<String> get _placeOptions {
    final options = [...meetingPlaces];
    final currentPlace = _placeController.text;
    if (currentPlace.isNotEmpty && !options.contains(currentPlace)) {
      options.add(currentPlace);
    }
    return options;
  }

  @override
  void initState() {
    super.initState();
    final meeting = widget.meeting;
    _titleController = TextEditingController(text: meeting?.title ?? '');
    _date = meeting?.date;
    _dateController = TextEditingController(
      text: _date == null ? '' : _formatDate(_date!),
    );
    _start = meeting?.start;
    _end = meeting?.end;
    _placeController = TextEditingController(text: meeting?.place ?? '');
    _descriptionController = TextEditingController(
      text: meeting?.description ?? '',
    );
    _participants = meeting?.participants ?? 1;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _placeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _date = DateTime(selected.year, selected.month, selected.day);
      _dateController.text = _formatDate(_date!);
    });
    if (_submitted) _formKey.currentState?.validate();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    final meeting = Meeting(
      id: widget.meeting?.id ?? '',
      title: _titleController.text.trim(),
      date: _date!,
      start: _start!,
      end: _end!,
      place: _placeController.text.trim(),
      participants: _participants,
      description: _descriptionController.text.trim(),
    );
    final provider = context.read<MeetingsProvider>();
    setState(() => _isSaving = true);
    final success = widget.meeting == null
        ? await provider.add(meeting)
        : await provider.update(meeting);
    if (!mounted) return;
    if (!success) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              provider.errorMessage ?? 'Не вдалося зберегти зустріч',
            ),
          ),
        );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Зустріч збережено')));
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.meeting != null;
    final timeOptions = _timeOptions;
    final placeOptions = _placeOptions;
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
      contentPadding: const EdgeInsets.all(24),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      actionsAlignment: MainAxisAlignment.end,
      title: Row(
        children: [
          Expanded(
            child: Text(
              isEditing ? 'Редагування зустрічі' : 'Нова зустріч',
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
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  label: 'Назва',
                  controller: _titleController,
                  autovalidateMode: _fieldAutovalidateMode,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Введіть назву зустрічі'
                      : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Дата',
                  controller: _dateController,
                  readOnly: true,
                  onTap: _pickDate,
                  autovalidateMode: _fieldAutovalidateMode,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                  validator: (value) => _date == null ? 'Оберіть дату' : null,
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final startField = DropdownButtonFormField<TimeOfDay>(
                      initialValue: _start,
                      isExpanded: true,
                      itemHeight: 48,
                      menuMaxHeight: 240,
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.muted,
                      ),
                      autovalidateMode: _fieldAutovalidateMode,
                      decoration: const InputDecoration(
                        labelText: 'Початок',
                        errorMaxLines: 2,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                      ),
                      items: [
                        for (final time in timeOptions)
                          DropdownMenuItem(
                            value: time,
                            child: Text(
                              formatTime(time),
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                      validator: (value) =>
                          value == null ? 'Оберіть час початку' : null,
                      onChanged: (value) {
                        setState(() => _start = value);
                        if (_submitted) _formKey.currentState?.validate();
                      },
                    );
                    final endField = DropdownButtonFormField<TimeOfDay>(
                      initialValue: _end,
                      isExpanded: true,
                      itemHeight: 48,
                      menuMaxHeight: 240,
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.muted,
                      ),
                      autovalidateMode: _fieldAutovalidateMode,
                      decoration: const InputDecoration(
                        labelText: 'Завершення',
                        errorMaxLines: 2,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                      ),
                      items: [
                        for (final time in timeOptions)
                          DropdownMenuItem(
                            value: time,
                            child: Text(
                              formatTime(time),
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                      validator: (value) {
                        if (value == null) return 'Оберіть час завершення';
                        if (_start != null &&
                            value.hour * 60 + value.minute <=
                                _start!.hour * 60 + _start!.minute) {
                          return 'Завершення має бути пізніше за початок';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() => _end = value);
                        if (_submitted) _formKey.currentState?.validate();
                      },
                    );
                    return constraints.maxWidth < 380
                        ? Column(
                            children: [
                              startField,
                              const SizedBox(height: 16),
                              endField,
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: startField),
                              const SizedBox(width: 16),
                              Expanded(child: endField),
                            ],
                          );
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: placeOptions.contains(_placeController.text)
                      ? _placeController.text
                      : null,
                  isExpanded: true,
                  itemHeight: 48,
                  menuMaxHeight: 240,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.muted,
                  ),
                  autovalidateMode: _fieldAutovalidateMode,
                  decoration: const InputDecoration(
                    labelText: 'Місце',
                    errorMaxLines: 2,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                  ),
                  items: [
                    for (final place in placeOptions)
                      DropdownMenuItem(
                        value: place,
                        child: Text(
                          place,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Оберіть місце' : null,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _placeController.text = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _participants,
                  isExpanded: true,
                  itemHeight: 48,
                  menuMaxHeight: 240,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.muted,
                  ),
                  autovalidateMode: _fieldAutovalidateMode,
                  decoration: const InputDecoration(
                    labelText: 'Кількість учасників',
                    errorMaxLines: 2,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                  ),
                  items: [
                    for (var count = 1; count <= 30; count++)
                      DropdownMenuItem(
                        value: count,
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _participants = value);
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Опис',
                  controller: _descriptionController,
                  maxLines: 3,
                  minLines: 2,
                  autovalidateMode: _fieldAutovalidateMode,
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
            onPressed: _save,
            isLoading: _isSaving,
          ),
        ),
      ],
    );
  }
}
