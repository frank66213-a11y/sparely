import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sparely/main.dart';

void main() {
  testWidgets('bottom nav shows three tabs and switches between them', (tester) async {
    await tester.pumpWidget(const SparelyApp());

    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);

    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
  });
}
