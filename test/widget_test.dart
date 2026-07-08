import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sparely/app_shell.dart';
import 'package:sparely/data/mock_wallet.dart';
import 'package:sparely/data/wallet_repository.dart';
import 'package:sparely/models/wallet_account.dart';
import 'package:sparely/models/wallet_transaction.dart';
import 'package:sparely/screens/auth_screen.dart';
import 'package:sparely/screens/register_screen.dart';
import 'package:sparely/services/hce_channel.dart';
import 'package:sparely/services/nfc_reader_channel.dart';
import 'package:sparely/theme/app_theme.dart';

class FakeWalletRepository implements WalletRepository {
  int checkoutCalls = 0;
  String? lastTapToken;
  int? lastPurchaseCents;
  int? lastCashPaidCents;

  @override
  Stream<WalletAccount?> watchAccount() => Stream.value(const WalletAccount(
        email: MockWallet.userEmail,
        balanceCents: MockWallet.balanceCents,
        rewardsCents: MockWallet.rewardsCents,
        coinsAvoided: MockWallet.coinsAvoided,
      ));

  @override
  Stream<List<WalletTransaction>> watchTransactions() =>
      Stream.value(MockWallet.transactions);

  @override
  Future<CheckoutResult> processCheckout({
    required String tapToken,
    required int purchaseCents,
    required int cashPaidCents,
    String? merchant,
  }) async {
    checkoutCalls++;
    lastTapToken = tapToken;
    lastPurchaseCents = purchaseCents;
    lastCashPaidCents = cashPaidCents;
    return CheckoutResult(
      changeCents: cashPaidCents - purchaseCents,
      rewardCents: 5,
      customerEmail: MockWallet.userEmail,
    );
  }

  @override
  Future<TapToken> createTapToken() async =>
      const TapToken(token: 'AB2CD3', expiresInSeconds: 120);
}

Widget _wrap(Widget child) =>
    MaterialApp(theme: AppTheme.light, home: child);

void main() {
  testWidgets('wallet tab shows balance card, stats, and recent activity',
      (tester) async {
    await tester.pumpWidget(_wrap(AppShell(repository: FakeWalletRepository())));
    await tester.pumpAndSettle();

    expect(find.text('Sparely Balance'), findsOneWidget);
    expect(find.text('\$4.87'), findsOneWidget);
    expect(find.text('Coins avoided'), findsOneWidget);
    expect(find.text('Rewards earned'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('Corner Market'), findsWidgets);
  });

  testWidgets('bottom nav switches tabs and activity shows all transactions',
      (tester) async {
    await tester.pumpWidget(_wrap(AppShell(repository: FakeWalletRepository())));
    await tester.pumpAndSettle();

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

  testWidgets('register flow: amounts, consent ask, code redeem, receipt',
      (tester) async {
    // Answer the NFC reader channel like a device without NFC so the
    // typed-code path renders (unmocked channels hang in tests).
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      NfcReaderChannel.channel,
      (call) async => call.method == 'isNfcAvailable' ? false : null,
    );

    final repo = FakeWalletRepository();
    await tester.pumpWidget(_wrap(RegisterScreen(repository: repo)));
    await tester.pumpAndSettle();

    // $15 purchase paid with $20 -> $5.00 change owed.
    await tester.enterText(find.byKey(const Key('pos-purchase')), '15');
    await tester.enterText(find.byKey(const Key('pos-cash')), '20.00');
    await tester.tap(find.byKey(const Key('pos-continue')));
    await tester.pumpAndSettle();

    // Consent stage: shows the ask, waits for tap/code (no NFC in
    // tests, so the typed-code path renders).
    expect(find.text('Save \$5.00 to Sparely?'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('pos-code')), 'AB2CD3');
    await tester.tap(find.byKey(const Key('pos-redeem')));
    await tester.pumpAndSettle();

    expect(repo.checkoutCalls, 1);
    expect(repo.lastTapToken, 'AB2CD3');
    expect(repo.lastPurchaseCents, 1500);
    expect(repo.lastCashPaidCents, 2000);
    expect(find.byKey(const Key('pos-success')), findsOneWidget);
    expect(find.text('\$5.00 sent to Sparely'), findsOneWidget);
  });

  testWidgets('register flow rejects invalid amounts', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      NfcReaderChannel.channel,
      (call) async => call.method == 'isNfcAvailable' ? false : null,
    );
    await tester.pumpWidget(
        _wrap(RegisterScreen(repository: FakeWalletRepository())));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('pos-purchase')), '10');
    await tester.enterText(find.byKey(const Key('pos-cash')), '5');
    await tester.tap(find.byKey(const Key('pos-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Cash paid must cover the purchase.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('pos-cash')), '10');
    await tester.tap(find.byKey(const Key('pos-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Exact payment — no change to save.'), findsOneWidget);
  });

  testWidgets('tap to pay screen shows the fallback code', (tester) async {
    // Unmocked platform channels hang forever in tests; answer the
    // HCE channel like a device without NFC.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      HceChannel.channel,
      (call) async => call.method == 'isNfcAvailable' ? false : null,
    );

    await tester.pumpWidget(_wrap(AppShell(repository: FakeWalletRepository())));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tap-to-pay')));
    // Route transition + the async token fetch, without pumpAndSettle
    // (the countdown timer never settles).
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    // No NFC in the test harness, so the code-only path renders.
    expect(find.text('NFC is unavailable on this device'), findsOneWidget);
    expect(find.text('A B 2 C D 3'), findsOneWidget);
    expect(find.textContaining('Refreshes in'), findsOneWidget);

    // Leave the screen so the countdown timer is disposed.
    await tester.pageBack();
    await tester.pumpAndSettle();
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
    await tester.tap(find.byKey(const Key('auth-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });
}
