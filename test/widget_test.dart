import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cally_app/main.dart';

void main() {
  testWidgets('Cally app loads login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const CallyApp());

    expect(find.text('Войти'), findsOneWidget);
    expect(find.text('Регистрация'), findsOneWidget);
  });
}