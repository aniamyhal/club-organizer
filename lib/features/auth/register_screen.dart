import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_background.dart';
import '../../core/widgets/auth_heading.dart';
import '../../core/widgets/primary_button.dart';
import 'auth_form_utils.dart';
import 'data/auth_repository.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authRepository = AuthRepository();
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authRepository.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
      );
      if (mounted) context.go('/home');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthBackground(
      maxWidth: 480,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeading(
              title: 'Реєстрація',
              subtitle: 'Створіть обліковий запис організатора',
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (context, constraints) {
                final firstName = AppTextField(
                  label: "Ім'я",
                  controller: _firstNameController,
                  validator: _requiredValidator("Введіть ім'я"),
                  enabled: !_isLoading,
                );
                final lastName = AppTextField(
                  label: 'Прізвище',
                  controller: _lastNameController,
                  validator: _requiredValidator('Введіть прізвище'),
                  enabled: !_isLoading,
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
              keyboardType: TextInputType.emailAddress,
              controller: _emailController,
              validator: validateEmail,
              enabled: !_isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Пароль',
              isPassword: true,
              helperText: 'Щонайменше 8 символів, літери та цифри',
              controller: _passwordController,
              validator: validatePassword,
              enabled: !_isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Підтвердіть пароль',
              isPassword: true,
              controller: _confirmPasswordController,
              validator: (value) => value != _passwordController.text
                  ? 'Паролі не збігаються'
                  : null,
              enabled: !_isLoading,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Зареєструватися',
              onPressed: _signUp,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Вже є обліковий запис? '),
                TextButton(
                  onPressed: _isLoading ? null : () => context.go('/login'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                  child: const Text(
                    'Увійти',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  FormFieldValidator<String> _requiredValidator(String message) =>
      (value) => value == null || value.trim().isEmpty ? message : null;
}
