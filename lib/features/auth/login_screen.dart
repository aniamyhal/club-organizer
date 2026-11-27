import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_background.dart';
import '../../core/widgets/auth_heading.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import 'auth_form_utils.dart';
import 'providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final success = await auth.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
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
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidateMode,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeading(
              title: 'Вхід',
              subtitle: 'Органайзер навчального гуртка',
            ),
            const SizedBox(height: 28),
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
              controller: _passwordController,
              enabled: !isLoading,
              validator: (value) =>
                  value == null || value.isEmpty ? 'Введіть пароль' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: isLoading
                    ? null
                    : () => context.push('/forgot-password'),
                child: const Text('Забули пароль?'),
              ),
            ),
            PrimaryButton(
              label: 'Увійти',
              onPressed: _signIn,
              isLoading: isLoading,
            ),
            const SizedBox(height: 24),
            const _DividerLabel(label: 'Немає облікового запису?'),
            const SizedBox(height: 16),
            SecondaryButton(
              label: 'Зареєструватися',
              onPressed: isLoading ? null : () => context.push('/register'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DividerLabel extends StatelessWidget {
  const _DividerLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Expanded(
          flex: 3,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
