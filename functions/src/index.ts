import {initializeApp} from "firebase-admin/app";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import * as functionsV1 from "firebase-functions/v1";
import {HttpsError, onCall} from "firebase-functions/v2/https";

initializeApp();
const db = getFirestore();

/**
 * Retailer-funded bonus per digital-change transaction, in cents.
 * Becomes a per-retailer setting in Phase 7.
 */
const BONUS_CENTS = 5;

/** Coins a customer would have received for `cents` of coin change. */
function coinCount(cents: number): number {
  let remaining = cents;
  let coins = 0;
  for (const denom of [25, 10, 5, 1]) {
    coins += Math.floor(remaining / denom);
    remaining %= denom;
  }
  return coins;
}

/** Creates the wallet document the moment an account is created. */
export const onUserCreated = functionsV1.auth.user().onCreate(async (user) => {
  await db.collection("users").doc(user.uid).set({
    email: user.email ?? null,
    balanceCents: 0,
    rewardsCents: 0,
    coinsAvoided: 0,
    createdAt: FieldValue.serverTimestamp(),
  });
});

/**
 * The single entry point for balance mutations.
 *
 * Simulates the POS side of a checkout: given the purchase total and
 * cash tendered, the coin portion of the change (plus the retailer
 * bonus) is credited to the caller's wallet inside a Firestore
 * transaction, and a ledger entry is written. Phase 6's POS flow will
 * call this same function on behalf of a scanned customer.
 */
export const processCheckout = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in to use the wallet.");
  }

  const purchaseCents = Math.round(Number(request.data?.purchaseCents));
  const cashPaidCents = Math.round(Number(request.data?.cashPaidCents));
  const merchant = String(request.data?.merchant ?? "Sparely Test Register");

  if (!Number.isFinite(purchaseCents) || !Number.isFinite(cashPaidCents)) {
    throw new HttpsError("invalid-argument", "Amounts must be numbers.");
  }
  if (purchaseCents <= 0 || cashPaidCents < purchaseCents) {
    throw new HttpsError(
      "invalid-argument",
      "Cash paid must cover the purchase amount.",
    );
  }

  // Only the coin portion of the change goes digital; whole dollars
  // are handed back as bills at the register.
  const digitalChangeCents = (cashPaidCents - purchaseCents) % 100;
  if (digitalChangeCents === 0) {
    throw new HttpsError(
      "failed-precondition",
      "No coin change due on this purchase.",
    );
  }

  const rewardCents = BONUS_CENTS;
  const coinsAvoided = coinCount(digitalChangeCents);
  const userRef = db.collection("users").doc(uid);
  const txRef = db.collection("transactions").doc();

  const newBalanceCents = await db.runTransaction(async (txn) => {
    const snap = await txn.get(userRef);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Wallet not found for this account.");
    }
    const balance =
      (snap.data()?.balanceCents ?? 0) + digitalChangeCents + rewardCents;

    txn.update(userRef, {
      balanceCents: balance,
      rewardsCents: FieldValue.increment(rewardCents),
      coinsAvoided: FieldValue.increment(coinsAvoided),
    });
    txn.set(txRef, {
      customerId: uid,
      merchant,
      purchaseCents,
      cashPaidCents,
      changeCents: digitalChangeCents,
      rewardCents,
      walletAppliedCents: 0,
      createdAt: FieldValue.serverTimestamp(),
    });
    return balance;
  });

  return {
    balanceCents: newBalanceCents,
    changeCents: digitalChangeCents,
    rewardCents,
    coinsAvoided,
  };
});
