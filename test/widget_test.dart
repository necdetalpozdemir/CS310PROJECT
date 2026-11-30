import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:myhabits/main.dart';
import 'package:myhabits/providers/auth_provider.dart';
import 'package:myhabits/screens/auth/welcome_screen.dart';

import 'fake_auth.dart';

void main() {
  testWidgets('A logged-out user starts on Welcome', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => fakeAuthProvider(),
        child: const MyHabitsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
