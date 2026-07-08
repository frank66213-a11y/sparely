import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/wallet_account.dart';
import '../models/wallet_transaction.dart';

/// Read-only streams of wallet state plus the checkout call.
/// The app never writes balances itself — processCheckout (a Cloud
/// Function) is the only mutation path, and it is invoked by the
/// REGISTER with the customer's tap token, never by customers on
/// their own behalf.
abstract class WalletRepository {
  Stream<WalletAccount?> watchAccount();
  Stream<List<WalletTransaction>> watchTransactions();
  Future<CheckoutResult> processCheckout({
    required String tapToken,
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

/// A checkout rejected by the server (expired code, bad amounts…),
/// carrying the human-readable reason for the cashier.
class CheckoutFailure implements Exception {
  const CheckoutFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class CheckoutResult {
  const CheckoutResult({
    required this.changeCents,
    required this.rewardCents,
    this.customerEmail,
  });

  final int changeCents;
  final int rewardCents;

  /// Whose wallet was credited (for the register's confirmation).
  final String? customerEmail;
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
    required String tapToken,
    required int purchaseCents,
    required int cashPaidCents,
    String? merchant,
  }) async {
    final callable =
        FirebaseFunctions.instance.httpsCallable('processCheckout');
    final HttpsCallableResult<Map<String, dynamic>> response;
    try {
      response = await callable.call<Map<String, dynamic>>({
        'tapToken': tapToken,
        'purchaseCents': purchaseCents,
        'cashPaidCents': cashPaidCents,
        'merchant': ?merchant,
      });
    } on FirebaseFunctionsException catch (e) {
      throw CheckoutFailure(e.message ?? 'Checkout failed. Try again.');
    }
    final data = response.data;
    return CheckoutResult(
      changeCents: (data['changeCents'] ?? 0) as int,
      rewardCents: (data['rewardCents'] ?? 0) as int,
      customerEmail: data['customerEmail'] as String?,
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
