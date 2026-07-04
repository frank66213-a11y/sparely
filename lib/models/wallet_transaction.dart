enum TransactionType { changeReceived, balanceApplied }

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.merchant,
    required this.type,
    required this.amount,
    required this.reward,
    required this.timestamp,
  });

  final String id;
  final String merchant;
  final TransactionType type;

  /// Digital change received, or wallet balance applied, in dollars.
  final double amount;

  /// Retailer-funded bonus in dollars (only on changeReceived).
  final double reward;

  final DateTime timestamp;
}
