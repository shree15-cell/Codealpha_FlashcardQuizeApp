// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codealpha_flashcard_quize/main.dart';

void main() {
  testWidgets('FlashLearn app loads and can open Study', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const FlashLearnApp());
    await tester.pumpAndSettle();

    expect(find.text('FlashLearn'), findsOneWidget);
    expect(find.text('0 XP'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);

    await tester.tap(find.text('Study'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Subject'), findsOneWidget);
    expect(find.text('What is C?'), findsOneWidget);
  });
}
