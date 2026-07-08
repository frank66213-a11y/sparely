import {randomInt} from "crypto";
import {initializeApp} from "firebase-admin/app";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import * as functionsV1 from "firebase-functions/v1";
import {HttpsError, onCall} from "firebase-functions/v2/https";

initializeApp();
const db = getFirestore();

/** Default retailer-funded bonus per transaction, in cents. */
const DEFAULT_BONUS_CENTS = 5;

/** Cap on the configurable per-transaction bonus. */
const MAX_BONUS_CENTS = 100;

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

/** Seconds a tap token stays valid after minting. */
const TAP_TOKEN_TTL_SECONDS = 120;

/**
 * Unambiguous alphabet for tap tokens (no 0/O, 1/I/L) so the
 * fallback code is easy for a cashier to type.
 */
const TOKEN_ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";

function randomToken(length: number): string {
  let out = "";
  for (let i = 0; i < length; i++) {
    out += TOKEN_ALPHABET[randomInt(TOKEN_ALPHABET.length)];
  }
  return out;
}

/**
 * Mints a short-lived identity token for a checkout tap. The
 * customer's phone broadcasts it over NFC (or shows it as a typeable
 * code); the retailer's register redeems it in Phase 6 to credit the
 * right wallet. The register never learns the customer's uid from the
 * client side, and a sniffed token dies in two minutes.
 */
export const createTapToken = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in to use the wallet.");
  }

  // Retry on the (unlikely) collision with a live token.
  for (let attempt = 0; attempt < 3; attempt++) {
    const token = randomToken(6);
    const ref = db.collection("tapTokens").doc(token);
    try {
      await ref.create({
        customerId: uid,
        createdAt: FieldValue.serverTimestamp(),
        expiresAt: Timestamp.fromMillis(
          Date.now() + TAP_TOKEN_TTL_SECONDS * 1000,
        ),
      });
      return {token, expiresInSeconds: TAP_TOKEN_TTL_SECONDS};
    } catch {
      // Document already exists; try another token.
    }
  }
  throw new HttpsError("internal", "Could not allocate a tap token.");
});

/**
 * Self-service store setup (MVP; vetting/approval is future work).
 * Having a retailer profile is what authorizes running a register.
 */
export const createRetailer = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in to set up a store.");
  }
  const name = String(request.data?.storeName ?? "").trim();
  if (name.length < 2 || name.length > 40) {
    throw new HttpsError(
      "invalid-argument",
      "Store names are 2-40 characters.",
    );
  }
  try {
    await db.collection("retailers").doc(uid).create({
      name,
      bonusCents: DEFAULT_BONUS_CENTS,
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch {
    throw new HttpsError("already-exists", "This account already has a store.");
  }
  return {name, bonusCents: DEFAULT_BONUS_CENTS};
});

/** Updates the store's digital-change bonus (0 disables it). */
export const updateRetailerSettings = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in to manage your store.");
  }
  const bonusCents = Math.round(Number(request.data?.bonusCents));
  if (!Number.isFinite(bonusCents) || bonusCents < 0 ||
      bonusCents > MAX_BONUS_CENTS) {
    throw new HttpsError(
      "invalid-argument",
      `Bonus must be between 0 and ${MAX_BONUS_CENTS} cents.`,
    );
  }
  const ref = db.collection("retailers").doc(uid);
  const snap = await ref.get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Set up your store first.");
  }
  await ref.update({bonusCents});
  return {bonusCents};
});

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
 * The single entry point for balance mutations — called by the
 * REGISTER, not the customer.
 *
 * The cashier enters the purchase and cash tendered; the customer
 * consents by tapping their phone (or giving their code), which hands
 * the register a short-lived tap token. This function redeems that
 * token: it resolves who tapped, burns the token (single use), and
 * credits the FULL change plus the retailer bonus to that customer
 * inside one Firestore transaction, appending a ledger entry.
 *
 * Registers are ordinary signed-in users for the MVP; retailer
 * accounts/roles arrive in Phase 7.
 */
export const processCheckout = onCall(async (request) => {
  const registerUid = request.auth?.uid;
  if (!registerUid) {
    throw new HttpsError("unauthenticated", "Sign in to run a register.");
  }

  const tapToken = String(request.data?.tapToken ?? "").trim().toUpperCase();
  const purchaseCents = Math.round(Number(request.data?.purchaseCents));
  const cashPaidCents = Math.round(Number(request.data?.cashPaidCents));

  if (!/^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$/.test(tapToken)) {
    throw new HttpsError(
      "invalid-argument",
      "That doesn't look like a valid tap code.",
    );
  }
  if (!Number.isFinite(purchaseCents) || !Number.isFinite(cashPaidCents)) {
    throw new HttpsError("invalid-argument", "Amounts must be numbers.");
  }
  if (purchaseCents <= 0 || cashPaidCents < purchaseCents) {
    throw new HttpsError(
      "invalid-argument",
      "Cash paid must cover the purchase amount.",
    );
  }

  // Full change goes digital — the customer chose Sparely instead of
  // cash back (product decision 2026-07-04; formerly coins only).
  const changeCents = cashPaidCents - purchaseCents;
  if (changeCents === 0) {
    throw new HttpsError(
      "failed-precondition",
      "No change due on this purchase.",
    );
  }

  // The "coins avoided" stat still counts physical coins: only the
  // sub-dollar part of the change would have been coins.
  const coinsAvoided = coinCount(changeCents % 100);
  const tokenRef = db.collection("tapTokens").doc(tapToken);
  const retailerRef = db.collection("retailers").doc(registerUid);
  const txRef = db.collection("transactions").doc();

  const result = await db.runTransaction(async (txn) => {
    const retailerSnap = await txn.get(retailerRef);
    if (!retailerSnap.exists) {
      throw new HttpsError(
        "permission-denied",
        "Set up your store before running a register.",
      );
    }
    const merchant = String(retailerSnap.data()?.name ?? "Sparely Store");
    const rewardCents = Math.min(
      Math.max((retailerSnap.data()?.bonusCents ?? DEFAULT_BONUS_CENTS), 0),
      MAX_BONUS_CENTS,
    );

    const tokenSnap = await txn.get(tokenRef);
    if (!tokenSnap.exists) {
      throw new HttpsError(
        "not-found",
        "Tap code not recognized — ask the customer to tap again.",
      );
    }
    const tokenData = tokenSnap.data() as {
      customerId: string;
      expiresAt: Timestamp;
    };
    if (tokenData.expiresAt.toMillis() < Date.now()) {
      throw new HttpsError(
        "deadline-exceeded",
        "Tap code expired — ask the customer to tap again.",
      );
    }
    if (tokenData.customerId === registerUid) {
      throw new HttpsError(
        "failed-precondition",
        "You can't send change to your own wallet.",
      );
    }

    const userRef = db.collection("users").doc(tokenData.customerId);
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "Wallet not found for this customer.");
    }

    const balance =
      (userSnap.data()?.balanceCents ?? 0) + changeCents + rewardCents;

    txn.delete(tokenRef); // Single use: a replayed token must fail.
    txn.update(userRef, {
      balanceCents: balance,
      rewardsCents: FieldValue.increment(rewardCents),
      coinsAvoided: FieldValue.increment(coinsAvoided),
    });
    txn.set(txRef, {
      customerId: tokenData.customerId,
      retailerId: registerUid,
      merchant,
      purchaseCents,
      cashPaidCents,
      changeCents,
      rewardCents,
      walletAppliedCents: 0,
      createdAt: FieldValue.serverTimestamp(),
    });
    return {
      balance,
      rewardCents,
      customerEmail: userSnap.data()?.email ?? null,
    };
  });

  return {
    changeCents,
    rewardCents: result.rewardCents,
    coinsAvoided,
    customerEmail: result.customerEmail,
  };
});
