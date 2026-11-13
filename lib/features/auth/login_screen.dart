import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_background.dart';
import '../../core/widgets/auth_heading.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import 'auth_form_utils.dart';
import 'data/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authRepository = AuthRepository();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authRepository.signIn(
        email: _emailController.text,
        password: _passwordController.text,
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
      child: Form(
        key: _formKey,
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
              enabled: !_isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Пароль',
              isPassword: true,
              controller: _passwordController,
              enabled: !_isLoading,
              validator: (value) =>
                  value == null || value.isEmpty ? 'Введіть пароль' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _isLoading
                    ? null
                    : () => context.push('/forgot-password'),
                child: const Text('Забули пароль?'),
              ),
            ),
            PrimaryButton(
              label: 'Увійти',
              onPressed: _signIn,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 24),
            const _DividerLabel(label: 'Немає облікового запису?'),
            const SizedBox(height: 16),
            SecondaryButton(
              label: 'Зареєструватися',
              onPressed: _isLoading ? null : () => context.push('/register'),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
