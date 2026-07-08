import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/retailer_profile.dart';
import '../models/wallet_account.dart';
import '../models/wallet_transaction.dart';

/// Read-only streams of wallet/store state plus the server calls.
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
  });
  Future<TapToken> createTapToken();

  /// null while loading is indistinguishable from "no store" at this
  /// level; screens treat the first event as authoritative.
  Stream<RetailerProfile?> watchRetailerProfile();
  Stream<List<WalletTransaction>> watchSales();
  Future<void> createRetailer(String storeName);
  Future<void> updateBonus(int bonusCents);
}

/// Short-lived identity token minted by the createTapToken function.
class TapToken {
  const TapToken({required this.token, required this.expiresInSeconds});

  final String token;
  final int expiresInSeconds;
}

/// A request rejected by the server (expired code, bad amounts, store
/// already exists…), carrying the human-readable reason.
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

  /// Calls a callable function, mapping server rejections to
  /// CheckoutFailure so screens can show the message verbatim.
  Future<Map<String, dynamic>> _call(
    String name, [
    Map<String, dynamic>? args,
  ]) async {
    final callable = FirebaseFunctions.instance.httpsCallable(name);
    try {
      final response = await callable.call<Map<String, dynamic>>(args);
      return response.data;
    } on FirebaseFunctionsException catch (e) {
      throw CheckoutFailure(e.message ?? 'Request failed. Try again.');
    }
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
  }) async {
    final data = await _call('processCheckout', {
      'tapToken': tapToken,
      'purchaseCents': purchaseCents,
      'cashPaidCents': cashPaidCents,
    });
    return CheckoutResult(
      changeCents: (data['changeCents'] ?? 0) as int,
      rewardCents: (data['rewardCents'] ?? 0) as int,
      customerEmail: data['customerEmail'] as String?,
    );
  }

  @override
  Future<TapToken> createTapToken() async {
    final data = await _call('createTapToken');
    return TapToken(
      token: (data['token'] ?? '') as String,
      expiresInSeconds: (data['expiresInSeconds'] ?? 0) as int,
    );
  }

  @override
  Stream<RetailerProfile?> watchRetailerProfile() {
    return _db.collection('retailers').doc(_uid).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : RetailerProfile.fromMap(data);
    });
  }

  @override
  Stream<List<WalletTransaction>> watchSales() {
    return _db
        .collection('transactions')
        .where('retailerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((query) => [
              for (final doc in query.docs)
                WalletTransaction.fromMap(doc.id, doc.data()),
            ]);
  }

  @override
  Future<void> createRetailer(String storeName) async {
    await _call('createRetailer', {'storeName': storeName});
  }

  @override
  Future<void> updateBonus(int bonusCents) async {
    await _call('updateRetailerSettings', {'bonusCents': bonusCents});
  }
}
