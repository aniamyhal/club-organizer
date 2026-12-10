import 'package:supabase_flutter/supabase_flutter.dart';

import 'firestore_error.dart';

/// Перетворює помилки Supabase Storage у зрозумілий текст для UI.
String storageErrorMessage(Object error) {
  if (error is StorageException) {
    final message = error.message.toLowerCase();
    if (message.contains('already exists') || message.contains('duplicate')) {
      return 'Файл з такою назвою вже існує. Перейменуйте його та спробуйте ще раз';
    }
    if (message.contains('bucket')) {
      return 'Сховище файлів недоступне';
    }
    if (message.contains('exceeded') || message.contains('too large')) {
      return 'Файл завеликий для завантаження';
    }
    return 'Не вдалося завантажити файл: ${error.message}';
  }
  if (error is StateError) return error.message;
  return firestoreErrorMessage(error);
}
