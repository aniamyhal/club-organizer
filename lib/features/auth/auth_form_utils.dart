import 'package:firebase_auth/firebase_auth.dart';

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
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'email-already-in-use' => 'Ця електронна пошта вже зареєстрована',
      'invalid-email' => 'Некоректна електронна пошта',
      'weak-password' =>
        passwordChange
            ? 'Новий пароль занадто простий'
            : 'Пароль надто простий',
      'user-not-found' => 'Обліковий запис не знайдено',
      'wrong-password' || 'invalid-credential' =>
        passwordChange
            ? 'Поточний пароль введено неправильно'
            : 'Неправильна пошта або пароль',
      'user-disabled' => 'Обліковий запис вимкнено',
      'too-many-requests' => 'Забагато спроб. Спробуйте пізніше',
      'network-request-failed' => 'Перевірте підключення до інтернету',
      'requires-recent-login' =>
        passwordChange
            ? 'Для зміни пароля увійдіть в обліковий запис повторно'
            : 'Увійдіть знову та повторіть спробу',
      'no-current-user' => 'Користувач не авторизований',
      'email-not-available' => 'Для цього облікового запису недоступна пошта',
      _ => error.message ?? 'Не вдалося виконати запит. Спробуйте ще раз',
    };
  }
  return 'Не вдалося виконати запит. Спробуйте ще раз';
}
