import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:bubbly/main.dart';

void main() {
  testWidgets('BubblyApp renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const BubblyApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Tap the bubble to start'), findsOneWidget);
  });
}
