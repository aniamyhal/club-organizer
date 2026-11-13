import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/app.dart';
import 'package:club_organizer/core/router/app_router.dart';

void main() {
  testWidgets('Показує екран входу', (WidgetTester tester) async {
    final refreshListenable = ValueNotifier(0);
    final router = createAppRouter(
      isLoggedIn: () => false,
      refreshListenable: refreshListenable,
    );
    addTearDown(router.dispose);
    addTearDown(refreshListenable.dispose);

    await tester.pumpWidget(ClubOrganizerApp(router: router));
    await tester.pumpAndSettle();
    expect(find.text('Вхід'), findsOneWidget);
  });

  testWidgets('Неавторизований користувач з /home переходить на вхід', (
    WidgetTester tester,
  ) async {
    final refreshListenable = ValueNotifier(0);
    final router = createAppRouter(
      isLoggedIn: () => false,
      refreshListenable: refreshListenable,
    );
    addTearDown(router.dispose);
    addTearDown(refreshListenable.dispose);

    await tester.pumpWidget(ClubOrganizerApp(router: router));
    await tester.pumpAndSettle();
    router.go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Вхід'), findsOneWidget);
  });
}