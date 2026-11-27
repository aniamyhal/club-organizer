import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_background.dart';
import '../../core/widgets/auth_heading.dart';
import '../../core/widgets/primary_button.dart';
import 'auth_form_utils.dart';
import 'providers/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendPasswordResetEmail() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final success = await auth.requestPasswordReset(
      email: _emailController.text,
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? _fallbackMessage)),
      );
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Посилання надіслано')));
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
              title: 'Відновлення пароля',
              subtitle: 'Введіть email, з яким ви реєструвалися. Ми надішлемо посилання для скидання пароля.',
            ),
            const SizedBox(height: 28),
            AppTextField(
              label: 'Електронна пошта',
              keyboardType: TextInputType.emailAddress,
              controller: _emailController,
              validator: validateEmail,
              enabled: !isLoading,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Надіслати посилання',
              onPressed: _sendPasswordResetEmail,
              isLoading: isLoading,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: isLoading ? null : () => context.go('/login'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('До входу'),
            ),
          ],
        ),
      ),
    );
  }
}
