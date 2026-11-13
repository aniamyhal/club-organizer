import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/features/profile/photo_url_validator.dart';

void main() {
  test('Порожнє значення відхиляється', () {
    expect(validatePhotoUrl(''), 'Вставте посилання на зображення');
  });

  test('HTTP посилання відхиляється', () {
    expect(
      validatePhotoUrl('http://example.com/photo.jpg'),
      'Посилання має починатися з https://',
    );
  });

  test('Посилання без схеми відхиляється', () {
    expect(
      validatePhotoUrl('example.com/photo.jpg'),
      'Посилання має починатися з https://',
    );
  });

  test('Коректне HTTPS посилання приймається', () {
    expect(validatePhotoUrl('https://example.com/photo.jpg'), isNull);
  });

  test('Посилання довше 2000 символів відхиляється', () {
    final longUrl = 'https://example.com/${'a' * 2000}';
    expect(validatePhotoUrl(longUrl), 'Посилання занадто довге');
  });
}
