import 'package:flutter_test/flutter_test.dart';

import 'package:sparely/main.dart';

void main() {
  testWidgets('Placeholder screen shows Sparely branding', (tester) async {
    await tester.pumpWidget(const SparelyApp());

    expect(find.text('Sparely'), findsOneWidget);
    expect(find.text('Digital change, not loose change.'), findsOneWidget);
  });
}
