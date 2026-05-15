import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_attendance/presentation/screens/auth/login_screen.dart';

void main() {
  testWidgets('Login screen renders email and password fields',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pump();

    expect(find.byType(TextFormField), findsWidgets);
  });
}
