enum TransactionType { changeReceived, balanceApplied }

/// One ledger entry (transactions/{id} in Firestore).
class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.merchant,
    required this.type,
    required this.amountCents,
    required this.rewardCents,
    required this.timestamp,
  });

  final String id;
  final String merchant;
  final TransactionType type;

  /// Digital change received, or wallet balance applied, in cents.
  final int amountCents;

  /// Retailer-funded bonus in cents (only on changeReceived).
  final int rewardCents;

  final DateTime timestamp;

  factory WalletTransaction.fromMap(String id, Map<String, dynamic> data) {
    final appliedCents = (data['walletAppliedCents'] ?? 0) as int;
    final applied = appliedCents > 0;
    return WalletTransaction(
      id: id,
      merchant: (data['merchant'] ?? 'Unknown') as String,
      type: applied
          ? TransactionType.balanceApplied
          : TransactionType.changeReceived,
      amountCents: applied ? appliedCents : (data['changeCents'] ?? 0) as int,
      rewardCents: (data['rewardCents'] ?? 0) as int,
      // Server timestamps arrive as Firestore Timestamps; they expose
      // toDate(). Falls back to now for just-written local echoes.
      timestamp: _toDate(data['createdAt']),
    );
  }

  static DateTime _toDate(Object? value) {
    if (value == null) return DateTime.now();
    final dynamic v = value;
    try {
      return v.toDate() as DateTime;
    } catch (_) {
      return DateTime.now();
    }
  }
}
