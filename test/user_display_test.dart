import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/features/auth/data/user_display.dart';

void main() {
  test('Розбирає повне ім’я з двох слів', () {
    final display = UserDisplay.fromUser(
      _FakeUser(displayName: 'Анна Мигаль', email: 'anna@example.com'),
    );

    expect(display.firstName, 'Анна');
    expect(display.lastName, 'Мигаль');
    expect(display.fullName, 'Анна Мигаль');
    expect(display.initials, 'АМ');
    expect(display.email, 'anna@example.com');
  });

  test('Для одного слова прізвище порожнє', () {
    final display = UserDisplay.fromUser(
      _FakeUser(displayName: 'Анна', email: 'anna@example.com'),
    );

    expect(display.firstName, 'Анна');
    expect(display.lastName, '');
    expect(display.fullName, 'Анна');
    expect(display.initials, 'А');
  });

  test('Для порожнього displayName використовує частину email', () {
    final display = UserDisplay.fromUser(
      _FakeUser(displayName: '  ', email: 'anna.myhal@example.com'),
    );

    expect(display.firstName, '');
    expect(display.lastName, '');
    expect(display.fullName, 'anna.myhal');
    expect(display.initials, 'AM');
  });
}

class _FakeUser implements User {
  _FakeUser({this.displayName, this.email});

  @override
  final String? displayName;

  @override
  final String? email;

  @override
  String? get photoURL => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
