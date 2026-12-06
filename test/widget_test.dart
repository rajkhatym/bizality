import 'package:bizality_v2/features/auth/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Login inabadilika kuwa usajili', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    expect(find.text('Ingia'), findsOneWidget);
    expect(find.text('Jina kamili'), findsNothing);

    await tester.tap(find.text('Huna akaunti? Jisajili'));
    await tester.pump();
    expect(find.text('Jisajili'), findsOneWidget);
    expect(find.text('Jina kamili'), findsOneWidget);

    await tester.tap(find.text('Jisajili'));
    await tester.pump();
    expect(find.text('Andika jina lako'), findsOneWidget);
    expect(find.text('Barua pepe si sahihi'), findsOneWidget);
  });
}
