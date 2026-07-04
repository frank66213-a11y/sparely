import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sparely/app_shell.dart';
import 'package:sparely/screens/auth_screen.dart';
import 'package:sparely/theme/app_theme.dart';

Widget _wrap(Widget child) =>
    MaterialApp(theme: AppTheme.light, home: child);

void main() {
  testWidgets('wallet tab shows balance card, stats, and recent activity',
      (tester) async {
    await tester.pumpWidget(_wrap(const AppShell()));

    expect(find.text('Sparely Balance'), findsOneWidget);
    expect(find.text('\$4.87'), findsOneWidget);
    expect(find.text('Coins avoided'), findsOneWidget);
    expect(find.text('Rewards earned'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('Corner Market'), findsWidgets);
  });

  testWidgets('bottom nav switches tabs and activity shows all transactions',
      (tester) async {
    await tester.pumpWidget(_wrap(const AppShell()));

    expect(find.byType(NavigationDestination), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);
    expect(find.text('GreenLeaf Grocers'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
    expect(find.text('Frank Rivera'), findsOneWidget);
    expect(find.text('Account details'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('sign-out')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('sign-out')), findsOneWidget);
  });

  testWidgets('auth screen validates empty and malformed input',
      (tester) async {
    await tester.pumpWidget(_wrap(const AuthScreen()));

    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('auth-email')), 'not-an-email');
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('auth screen toggles between sign in and sign up',
      (tester) async {
    await tester.pumpWidget(_wrap(const AuthScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);

    await tester.tap(find.byKey(const Key('auth-toggle')));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Create account'), findsWidgets);
  });
}
