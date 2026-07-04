import '../models/wallet_transaction.dart';

/// Fixture data. The app streams real data from Firestore since
/// Phase 4; this remains for widget tests and profile placeholders
/// (name/avatar until account editing exists).
class MockWallet {
  MockWallet._();

  static const balanceCents = 487;
  static const coinsAvoided = 142;
  static const rewardsCents = 115;

  static const userName = 'Frank Rivera';
  static const userEmail = 'frank66213@gmail.com';
  static const userInitials = 'FR';
  static const memberSince = 'June 2026';

  static final transactions = [
    WalletTransaction(
      id: 't1',
      merchant: 'Corner Market',
      type: TransactionType.changeReceived,
      amountCents: 27,
      rewardCents: 5,
      timestamp: DateTime(2026, 7, 2, 17, 42),
    ),
    WalletTransaction(
      id: 't2',
      merchant: 'Daily Grind Coffee',
      type: TransactionType.changeReceived,
      amountCents: 63,
      rewardCents: 5,
      timestamp: DateTime(2026, 7, 2, 8, 15),
    ),
    WalletTransaction(
      id: 't3',
      merchant: 'Corner Market',
      type: TransactionType.balanceApplied,
      amountCents: 150,
      rewardCents: 0,
      timestamp: DateTime(2026, 7, 1, 18, 03),
    ),
    WalletTransaction(
      id: 't4',
      merchant: 'Sunrise Bakery',
      type: TransactionType.changeReceived,
      amountCents: 41,
      rewardCents: 5,
      timestamp: DateTime(2026, 6, 30, 12, 27),
    ),
    WalletTransaction(
      id: 't5',
      merchant: 'GreenLeaf Grocers',
      type: TransactionType.changeReceived,
      amountCents: 88,
      rewardCents: 5,
      timestamp: DateTime(2026, 6, 29, 19, 51),
    ),
    WalletTransaction(
      id: 't6',
      merchant: 'Daily Grind Coffee',
      type: TransactionType.balanceApplied,
      amountCents: 200,
      rewardCents: 0,
      timestamp: DateTime(2026, 6, 28, 8, 22),
    ),
    WalletTransaction(
      id: 't7',
      merchant: 'Corner Market',
      type: TransactionType.changeReceived,
      amountCents: 34,
      rewardCents: 5,
      timestamp: DateTime(2026, 6, 27, 17, 09),
    ),
  ];
}
