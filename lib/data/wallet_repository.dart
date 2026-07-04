import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/wallet_account.dart';
import '../models/wallet_transaction.dart';

/// Read-only streams of wallet state plus the checkout call.
/// The app never writes balances itself — processCheckout (a Cloud
/// Function) is the only mutation path.
abstract class WalletRepository {
  Stream<WalletAccount?> watchAccount();
  Stream<List<WalletTransaction>> watchTransactions();
  Future<CheckoutResult> processCheckout({
    required int purchaseCents,
    required int cashPaidCents,
    String? merchant,
  });
  Future<TapToken> createTapToken();
}

/// Short-lived identity token minted by the createTapToken function.
class TapToken {
  const TapToken({required this.token, required this.expiresInSeconds});

  final String token;
  final int expiresInSeconds;
}

class CheckoutResult {
  const CheckoutResult({
    required this.balanceCents,
    required this.changeCents,
    required this.rewardCents,
  });

  final int balanceCents;
  final int changeCents;
  final int rewardCents;
}

class FirestoreWalletRepository implements WalletRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('No signed-in user; AuthGate should prevent this.');
    }
    return user.uid;
  }

  @override
  Stream<WalletAccount?> watchAccount() {
    return _db.collection('users').doc(_uid).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : WalletAccount.fromMap(data);
    });
  }

  @override
  Stream<List<WalletTransaction>> watchTransactions() {
    return _db
        .collection('transactions')
        .where('customerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((query) => [
              for (final doc in query.docs)
                WalletTransaction.fromMap(doc.id, doc.data()),
            ]);
  }

  @override
  Future<CheckoutResult> processCheckout({
    required int purchaseCents,
    required int cashPaidCents,
    String? merchant,
  }) async {
    final callable =
        FirebaseFunctions.instance.httpsCallable('processCheckout');
    final response = await callable.call<Map<String, dynamic>>({
      'purchaseCents': purchaseCents,
      'cashPaidCents': cashPaidCents,
      'merchant': ?merchant,
    });
    final data = response.data;
    return CheckoutResult(
      balanceCents: (data['balanceCents'] ?? 0) as int,
      changeCents: (data['changeCents'] ?? 0) as int,
      rewardCents: (data['rewardCents'] ?? 0) as int,
    );
  }

  @override
  Future<TapToken> createTapToken() async {
    final callable =
        FirebaseFunctions.instance.httpsCallable('createTapToken');
    final response = await callable.call<Map<String, dynamic>>();
    final data = response.data;
    return TapToken(
      token: (data['token'] ?? '') as String,
      expiresInSeconds: (data['expiresInSeconds'] ?? 0) as int,
    );
  }
}
