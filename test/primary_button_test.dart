import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/core/widgets/primary_button.dart';

void main() {
  testWidgets('Показує індикатор і вимикається під час завантаження', (
    WidgetTester tester,
  ) async {
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            label: 'Надіслати',
            onPressed: () => pressed = true,
            isLoading: true,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(pressed, isFalse);
  });
}
