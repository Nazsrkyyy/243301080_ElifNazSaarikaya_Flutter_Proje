import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Arayüz duman testi', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Akıllı bakım')),
        ),
      ),
    );
    expect(find.text('Akıllı bakım'), findsOneWidget);
  });
}
