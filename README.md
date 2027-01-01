# Sparely

**Skip the coins. Keep your change on your phone.**

Sparely is a working Android prototype that lets a store send a cash customer's change to a digital wallet instead of handing back bills and coins. The customer chooses each time.

> Balances are simulated. Sparely does not handle real money, and it has not been launched.

## How it works

1. The cashier enters the purchase and the cash received, such as $14.35 and $20.
2. The register asks, "Save $5.65 to Sparely?"
3. If the customer agrees, they tap their phone (NFC) or give the cashier a 6-character code.
4. The change goes to their wallet, plus a small bonus funded by the store.

## What works

- Email sign-up and sign-in
- Customer wallet with balance, rewards and history
- NFC tap, with a single-use backup code that expires after 2 minutes
- Store register
- Store dashboard with recent sales and a bonus setting
- Balances that only server code can change

## What's next

- Spending the balance at checkout (not built yet)
- Profile details (the name shown is a placeholder)
- Automated tests for the server code
- A small store pilot with simulated money
- Legal advice and a licensed payments partner before any real money is used

## Built with

- **App:** Flutter and Dart, with Kotlin for NFC on Android
- **Server:** Firebase Authentication, Cloud Firestore, and Cloud Functions in TypeScript

## Running it locally

You need Flutter, the Android SDK, Node.js, the Firebase CLI and Java 21 or later for the Firebase emulators.

1. In `lib/main.dart`, set `_emulatorHost` to your computer's local network IP address.
2. Build the server code and start the local backend:

   ```
   cd functions
   npm install
   npm run build
   cd ..
   firebase emulators:start --only auth,firestore,functions
   ```

3. In a second terminal, start the app on an Android device or emulator:

   ```
   flutter run
   ```

Android emulators can't do a real NFC tap, so use the 6-character code there.

## Project notes

See [PROJECT_HISTORY.md](PROJECT_HISTORY.md) for the original plan and design decisions.
