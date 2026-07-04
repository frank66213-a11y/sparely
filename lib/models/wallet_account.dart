/// The user's wallet document (users/{uid} in Firestore).
class WalletAccount {
  const WalletAccount({
    required this.email,
    required this.balanceCents,
    required this.rewardsCents,
    required this.coinsAvoided,
  });

  final String email;
  final int balanceCents;
  final int rewardsCents;
  final int coinsAvoided;

  factory WalletAccount.fromMap(Map<String, dynamic> data) {
    return WalletAccount(
      email: (data['email'] ?? '') as String,
      balanceCents: (data['balanceCents'] ?? 0) as int,
      rewardsCents: (data['rewardsCents'] ?? 0) as int,
      coinsAvoided: (data['coinsAvoided'] ?? 0) as int,
    );
  }
}
