# Sparely

Fintech prototype: digital change wallet + retail checkout platform.
Instead of dispensing coin change, the register transfers change into
the customer's digital wallet, applied at future checkouts.

Read PROJECT_HISTORY.md for full context, decisions, and design tokens.

## Stack
- Flutter (mobile app for both customer and retailer modes)
- Firebase: Auth, Firestore, Cloud Functions, Storage, FCM
- Dart for all app code; TypeScript for Cloud Functions

## Product context
- MVP: no real banking, wallet balances are simulated
- Customer app: wallet balance, NFC tap to identify at register, transaction history
- Retailer POS: enter purchase + tendered, customer taps phone (or gives code), send change
- Retailer dashboard: daily change issued, transaction table, settings
- Digital change bonus (a few cents per transaction) is retailer-funded

## Build phases (current progress)
- [x] Web prototype (validated UX in browser)
- [x] Phase 0: Flutter scaffold that runs on emulator with a placeholder screen
- [x] Phase 1: App shell + navigation + theme
- [x] Phase 2: Wallet UI with hardcoded local data
- [x] Phase 3: Firebase Auth (email)
- [x] Phase 4: Firestore wallet ledger via Cloud Functions
- [x] Phase 5: NFC tap identity — HCE tap token + code fallback (physical-device tap test still owed)
- [x] Phase 6: Retailer POS flow — register redeems tap/code, credits full change + bonus
- [x] Phase 7: Retailer dashboard + admin — retailer roles, dashboard, bonus setting. MVP COMPLETE.

## Working rules
- One phase at a time; do not skip ahead
- After each working change, commit with `git commit`
- Balance mutations must go through Cloud Functions, never client-side writes
- Ask clarifying questions if any part of a phase is ambiguous — do not guess
- Match the prototype's visual style: white surfaces, blue (#2563eb) primary, emerald (#10b981) accent
- Update the build phase checklist above after completing each phase
