import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_background.dart';
import '../../core/widgets/auth_heading.dart';
import '../../core/widgets/primary_button.dart';
import 'auth_form_utils.dart';
import 'data/auth_repository.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _authRepository = AuthRepository();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendPasswordResetEmail() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authRepository.sendPasswordResetEmail(
        email: _emailController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Посилання надіслано')));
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
              title: 'Відновлення пароля',
              subtitle: 'Введіть email, з яким ви реєструвалися. Ми надішлемо посилання для скидання пароля.',
            ),
            const SizedBox(height: 28),
            AppTextField(
              label: 'Електронна пошта',
              keyboardType: TextInputType.emailAddress,
              controller: _emailController,
              validator: validateEmail,
              enabled: !_isLoading,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Надіслати посилання',
              onPressed: _sendPasswordResetEmail,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _isLoading ? null : () => context.go('/login'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('До входу'),
            ),
          ],
        ),
      ),
    );
  }
}
