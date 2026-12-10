import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_background.dart';
import '../../core/widgets/auth_heading.dart';
import '../../core/widgets/primary_button.dart';
import '../profile/providers/profile_provider.dart';
import 'auth_form_utils.dart';
import 'providers/auth_provider.dart';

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
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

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
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final success = await auth.register(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
      final profile = context.read<ProfileProvider>();
      final created = await profile.createProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        photoUrl: auth.currentUser?.photoURL,
      );
      if (!mounted) return;
      if (!created) {
        final message =
            profile.errorMessage ?? 'Не вдалося створити профіль користувача';
        debugPrint('Не вдалося створити профіль: $message');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      context.go('/home');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(auth.errorMessage ?? _fallbackMessage)),
    );
  }

  static const _fallbackMessage = 'Не вдалося виконати дію. Спробуйте ще раз';

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return AuthBackground(
      maxWidth: 480,
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidateMode,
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
                  enabled: !isLoading,
                );
                final lastName = AppTextField(
                  label: 'Прізвище',
                  controller: _lastNameController,
                  validator: _requiredValidator('Введіть прізвище'),
                  enabled: !isLoading,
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
              enabled: !isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Пароль',
              isPassword: true,
              helperText: 'Щонайменше 8 символів, літери та цифри',
              controller: _passwordController,
              validator: validatePassword,
              enabled: !isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Підтвердіть пароль',
              isPassword: true,
              controller: _confirmPasswordController,
              validator: (value) => value != _passwordController.text
                  ? 'Паролі не збігаються'
                  : null,
              enabled: !isLoading,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Зареєструватися',
              onPressed: _signUp,
              isLoading: isLoading,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Вже є обліковий запис? '),
                TextButton(
                  onPressed: isLoading ? null : () => context.go('/login'),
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
