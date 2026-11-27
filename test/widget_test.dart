import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/app.dart';
import 'package:club_organizer/core/router/app_router.dart';
import 'package:club_organizer/features/auth/data/auth_repository.dart';
import 'package:club_organizer/features/auth/providers/auth_provider.dart';

class _FakeAuthRepository extends AuthRepository {
  final StreamController<User?> _controller =
      StreamController<User?>.broadcast();
  User? _user;

  @override
  Stream<User?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  User? get currentUser => _user;

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  Future<void> close() => _controller.close();
}

Future<AuthProvider> _createAuthProvider(WidgetTester tester) async {
  final repository = _FakeAuthRepository();
  final provider = AuthProvider(repository: repository);
  addTearDown(provider.dispose);
  addTearDown(repository.close);
  await provider.initialize();
  return provider;
}

void main() {
  testWidgets('Показує екран входу', (WidgetTester tester) async {
    final refreshListenable = ValueNotifier(0);
    final authProvider = await _createAuthProvider(tester);
    final router = createAppRouter(
      isLoggedIn: () => false,
      refreshListenable: refreshListenable,
    );
    addTearDown(router.dispose);
    addTearDown(refreshListenable.dispose);

    await tester.pumpWidget(
      ClubOrganizerApp(router: router, authProvider: authProvider),
    );
    await tester.pumpAndSettle();
    expect(find.text('Вхід'), findsOneWidget);
  });

  testWidgets('Неавторизований користувач з /home переходить на вхід', (
    WidgetTester tester,
  ) async {
    final refreshListenable = ValueNotifier(0);
    final authProvider = await _createAuthProvider(tester);
    final router = createAppRouter(
      isLoggedIn: () => false,
      refreshListenable: refreshListenable,
    );
    addTearDown(router.dispose);
    addTearDown(refreshListenable.dispose);

    await tester.pumpWidget(
      ClubOrganizerApp(router: router, authProvider: authProvider),
    );
    await tester.pumpAndSettle();
    router.go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Вхід'), findsOneWidget);
  });
}
