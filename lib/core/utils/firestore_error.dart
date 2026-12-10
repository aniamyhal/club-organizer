import 'package:cloud_firestore/cloud_firestore.dart';

/// Перетворює технічні помилки Firestore у зрозумілий текст для UI.
String firestoreErrorMessage(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' => 'Немає доступу до даних гуртка',
      'unavailable' => 'Немає зв’язку з Firestore. Перевірте інтернет',
      'failed-precondition' => 'Запит потребує додаткового налаштування',
      'not-found' => 'Запис не знайдено',
      _ => 'Помилка Firestore: ${error.message ?? error.code}',
    };
  }
  if (error is StateError) return error.message;
  return 'Не вдалося виконати операцію. Спробуйте ще раз.';
}
