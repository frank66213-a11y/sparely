import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sparely/main.dart';

void main() {
  testWidgets('wallet tab shows balance card, stats, and recent activity',
      (tester) async {
    await tester.pumpWidget(const SparelyApp());

    expect(find.text('Sparely Balance'), findsOneWidget);
    expect(find.text('\$4.87'), findsOneWidget);
    expect(find.text('Coins avoided'), findsOneWidget);
    expect(find.text('Rewards earned'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('Corner Market'), findsWidgets);
  });

  testWidgets('bottom nav switches tabs and activity shows all transactions',
      (tester) async {
    await tester.pumpWidget(const SparelyApp());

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
  });
}
