import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../auth/auth_form_utils.dart';
import '../auth/data/auth_repository.dart';

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authRepository = AuthRepository();
  bool _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authRepository.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Пароль змінено')));
    } catch (error) {
      if (!mounted) return;
      final requiresRecentLogin =
          error is FirebaseAuthException &&
          error.code == 'requires-recent-login';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authErrorMessage(error, passwordChange: true)),
          action: requiresRecentLogin
              ? SnackBarAction(label: 'Увійти знову', onPressed: _signInAgain)
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInAgain() async {
    try {
      await _authRepository.signOut();
      if (!mounted) return;
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.go('/login');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AlertDialog(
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
            const Expanded(
              child: Text(
                'Заміна пароля',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Закрити',
              onPressed: _isLoading ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  label: 'Поточний пароль',
                  obscureText: true,
                  showVisibilityToggle: false,
                  controller: _currentPasswordController,
                  enabled: !_isLoading,
                  validator: (value) => value == null || value.isEmpty
                      ? 'Введіть поточний пароль'
                      : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Новий пароль',
                  obscureText: true,
                  showVisibilityToggle: false,
                  controller: _newPasswordController,
                  enabled: !_isLoading,
                  validator: (value) {
                    final passwordError = validatePassword(value);
                    if (passwordError != null) return passwordError;
                    if (value == _currentPasswordController.text) {
                      return 'Новий пароль має відрізнятися від поточного';
                    }
                    return null;
                  },
                  helperText: 'Щонайменше 8 символів, літери та цифри',
                  helperStyle: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Підтвердіть новий пароль',
                  obscureText: true,
                  showVisibilityToggle: false,
                  controller: _confirmPasswordController,
                  enabled: !_isLoading,
                  validator: (value) => value != _newPasswordController.text
                      ? 'Паролі не збігаються'
                      : null,
                  helperText: 'Введіть новий пароль',
                  helperStyle: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Скасувати'),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: _isLoading ? null : _changePassword,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(90, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('Змінити'),
          ),
        ],
      ),
    );
  }
}
