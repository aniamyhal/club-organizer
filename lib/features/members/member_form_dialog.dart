import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../members/models/member.dart';
import 'providers/members_provider.dart';

class MemberFormDialog extends StatefulWidget {
  const MemberFormDialog({super.key, this.member});

  final Member? member;

  @override
  State<MemberFormDialog> createState() => _MemberFormDialogState();
}

class _MemberFormDialogState extends State<MemberFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _isSaving = false;

  bool get _isEditing => widget.member != null;

  String get _initials {
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    return '${first.isEmpty ? '' : first[0].toUpperCase()}'
        '${last.isEmpty ? '' : last[0].toUpperCase()}';
  }

  @override
  void initState() {
    super.initState();
    final member = widget.member;
    _firstNameController = TextEditingController(text: member?.firstName ?? '');
    _lastNameController = TextEditingController(text: member?.lastName ?? '');
    _emailController = TextEditingController(text: member?.email ?? '');
    _phoneController = TextEditingController(text: member?.phone ?? '+380 ');
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Введіть електронну пошту';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Введіть коректну електронну пошту';
    }
    if (context.read<MembersProvider>().isEmailTaken(
      email,
      excludeId: widget.member?.id,
    )) {
      return 'Учасник із такою поштою вже існує';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty || phone == '+380') return 'Введіть номер телефону';
    if (!RegExp(r'^\+380\s?\d{2}\s?\d{3}\s?\d{2}\s?\d{2}$').hasMatch(phone)) {
      return 'Введіть коректний номер телефону';
    }
    return null;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (_formKey.currentState?.validate() != true) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    final provider = context.read<MembersProvider>();
    final member = Member(
      id: widget.member?.id ?? '',
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
    );
    setState(() => _isSaving = true);
    final success = _isEditing
        ? await provider.update(member)
        : await provider.add(member);
    if (!mounted) return;
    if (!success) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              provider.errorMessage ?? 'Не вдалося зберегти учасника',
            ),
          ),
        );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Учасника збережено')));
  }

  @override
  Widget build(BuildContext context) {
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
              _isEditing ? 'Редагування учасника' : 'Новий учасник',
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
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.primaryContainer,
                  child: _initials.isEmpty
                      ? const Icon(
                          Icons.person_outline,
                          color: AppColors.primary,
                          size: 32,
                        )
                      : Text(
                          _initials,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final firstName = AppTextField(
                      label: "Ім'я",
                      controller: _firstNameController,
                      onChanged: (_) => setState(() {}),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? "Введіть ім'я"
                          : null,
                    );
                    final lastName = AppTextField(
                      label: 'Прізвище',
                      controller: _lastNameController,
                      onChanged: (_) => setState(() {}),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Введіть прізвище'
                          : null,
                    );
                    return constraints.maxWidth < 360
                        ? Column(
                            children: [
                              firstName,
                              const SizedBox(height: 16),
                              lastName,
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: firstName),
                              const SizedBox(width: 16),
                              Expanded(child: lastName),
                            ],
                          );
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Електронна пошта',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Телефон',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: _validatePhone,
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
