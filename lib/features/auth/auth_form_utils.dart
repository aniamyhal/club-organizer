import 'package:firebase_auth/firebase_auth.dart';

import 'data/auth_repository.dart';

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Введіть електронну пошту';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Введіть коректну електронну пошту';
  }
  return null;
}

String? validatePassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Введіть пароль';
  if (password.length < 8 ||
      !RegExp(r'[A-Za-zА-Яа-яІіЇїЄєҐґ]').hasMatch(password) ||
      !RegExp(r'\d').hasMatch(password)) {
    return 'Щонайменше 8 символів, літери та цифри';
  }
  return null;
}

String authErrorMessage(Object error, {bool passwordChange = false}) {
  final code = switch (error) {
    FirebaseAuthException(:final code) => code,
    AuthException(:final code) => code,
    _ => null,
  };
  if (code == null) return _fallbackMessage;

  return switch (code) {
    'email-already-in-use' => 'Ця електронна пошта вже зареєстрована',
    'invalid-email' => 'Некоректна електронна пошта',
    'weak-password' =>
      passwordChange
          ? 'Новий пароль занадто простий'
          : 'Пароль занадто простий',
    'user-not-found' => 'Обліковий запис не знайдено',
    'wrong-password' || 'invalid-credential' =>
      passwordChange
          ? 'Поточний пароль вказано неправильно'
          : 'Невірна пошта або пароль',
    'user-disabled' => 'Обліковий запис заблокований',
    'no-current-user' => 'Спочатку увійдіть в акаунт',
    'email-not-available' => 'У цього акаунта немає електронної пошти',
    'requires-recent-login' =>
      'Потрібно повторно увійти в акаунт, щоб виконати цю дію',
    'network-request-failed' =>
      'Немає з’єднання з мережею. Перевірте інтернет і спробуйте ще раз',
    'too-many-requests' =>
      'Забагато спроб. Зачекайте кілька хвилин і спробуйте знову',
    'operation-not-allowed' => 'Цей спосіб входу наразі недоступний',
    _ => _fallbackMessage,
  };
}

const _fallbackMessage = 'Не вдалося виконати дію. Спробуйте ще раз';
