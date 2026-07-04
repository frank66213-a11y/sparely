import '../models/wallet_transaction.dart';

/// Hardcoded wallet data for Phase 2. Replaced by Firestore in Phase 4.
class MockWallet {
  MockWallet._();

  static const balance = 4.87;
  static const coinsAvoided = 142;
  static const rewardsEarned = 1.15;

  static const userName = 'Frank Rivera';
  static const userEmail = 'frank66213@gmail.com';
  static const userInitials = 'FR';
  static const memberSince = 'June 2026';

  static final transactions = [
    WalletTransaction(
      id: 't1',
      merchant: 'Corner Market',
      type: TransactionType.changeReceived,
      amount: 0.27,
      reward: 0.05,
      timestamp: DateTime(2026, 7, 2, 17, 42),
    ),
    WalletTransaction(
      id: 't2',
      merchant: 'Daily Grind Coffee',
      type: TransactionType.changeReceived,
      amount: 0.63,
      reward: 0.05,
      timestamp: DateTime(2026, 7, 2, 8, 15),
    ),
    WalletTransaction(
      id: 't3',
      merchant: 'Corner Market',
      type: TransactionType.balanceApplied,
      amount: 1.50,
      reward: 0,
      timestamp: DateTime(2026, 7, 1, 18, 03),
    ),
    WalletTransaction(
      id: 't4',
      merchant: 'Sunrise Bakery',
      type: TransactionType.changeReceived,
      amount: 0.41,
      reward: 0.05,
      timestamp: DateTime(2026, 6, 30, 12, 27),
    ),
    WalletTransaction(
      id: 't5',
      merchant: 'GreenLeaf Grocers',
      type: TransactionType.changeReceived,
      amount: 0.88,
      reward: 0.05,
      timestamp: DateTime(2026, 6, 29, 19, 51),
    ),
    WalletTransaction(
      id: 't6',
      merchant: 'Daily Grind Coffee',
      type: TransactionType.balanceApplied,
      amount: 2.00,
      reward: 0,
      timestamp: DateTime(2026, 6, 28, 8, 22),
    ),
    WalletTransaction(
      id: 't7',
      merchant: 'Corner Market',
      type: TransactionType.changeReceived,
      amount: 0.34,
      reward: 0.05,
      timestamp: DateTime(2026, 6, 27, 17, 09),
    ),
  ];
}
