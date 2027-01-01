# Sparely — Project History & Decisions

This file captures the planning conversation that happened before coding began.
Claude Code should read this alongside CLAUDE.md for full context.

---

## What is Sparely?

A fintech platform that lets customers skip cash change at retail checkout
entirely, by choice. Instead of a cashier counting out bills and coins, the
register asks if the customer wants their change sent to their digital wallet
instead - any amount, not just coins (changed from "coins only" 2026-07-04).
That balance is spendable at future checkouts.

This is NOT a digital piggy bank. The long-term vision is checkout infrastructure:
wallet + loyalty + rewards + retailer analytics.

## The Problem

- Purchase: $15.00, customer pays with a $20 bill → $5.00 change owed
- Traditional: cashier counts out bills and coins → cash goes to pockets/jars/lost
- Billions in physical change go inactive, retailers waste time managing cash drawers
- Checkout is slower, customers accumulate money they never spend

## The Solution

- Register asks: "Save $5.00 to Sparely?" — customer's choice, every transaction
- If yes, customer taps their phone on the register (Apple Pay-style NFC tap)
- Register sends the full change digitally to the customer's Sparely wallet
- Customer's wallet balance grows over time
- At next checkout: "Apply Sparely Balance? YES" → reduces purchase price
- Retailers can add a small bonus (e.g. +5¢) as incentive to go digital

## MVP Scope (what we're building now)

- Customer mobile app (Flutter)
- Retailer POS flow (Flutter, same app with role switching)
- Retailer dashboard (stats, transactions, settings)
- Backend: Firebase Auth, Firestore, Cloud Functions
- Wallet balances are SIMULATED — no real banking integration yet
- No real POS hardware integration yet

## What's already done

### Web Prototype (validated)
Built an interactive React prototype in claude.ai that includes:
- **Customer phone app**: wallet balance card, QR code, transaction history,
  coins avoided counter, rewards earned
- **Store POS register**: purchase amount + cash tendered inputs, QR scan
  simulation, wallet balance application, digital change breakdown, bonus rewards
- **Retailer dashboard**: KPI cards (change issued, transactions, redeemed,
  rewards, time saved), bar chart of weekly change issued, transaction table,
  configurable bonus amount, active wallets count

All three views share state — completing a sale on the POS instantly updates
the customer's phone and the dashboard. This prototype validated the UX flows
and is the visual reference for the Flutter build.

### Design tokens from the prototype
- Primary blue: #2563eb
- Emerald accent: #10b981 (rewards, positive amounts)
- Background: slate-100 (#f1f5f9)
- Card surfaces: white with ring-1 ring-slate-200
- Font: system sans-serif
- Border radius: rounded-2xl (16px) for cards, rounded-full for pills/buttons
- Balance card: gradient from-blue-600 to-blue-800

## Tech Decisions

| Decision | Choice | Why |
|----------|--------|-----|
| Mobile framework | Flutter | Cross-platform, single codebase for iOS + Android |
| Backend | Firebase | Fast MVP: Auth, Firestore, Cloud Functions, no server management |
| Cloud Functions language | TypeScript | Standard for Firebase functions |
| Balance mutations | Cloud Functions only | Security: client can't directly write balances |
| Auth method (MVP) | Email/password | Simplest to implement, add Google/Apple later |
| Digital change scope | Full change amount, customer's choice (changed from coins-only, 2026-07-04) | User wants "skip cash change entirely" as the pitch, not just loose coins; register always asks consent before crediting |
| Customer identification at POS | NFC tap (changed from QR, 2026-07-04) | Phone emulates an NFC tag (HCE) broadcasting a short-lived tap token; 6-char code fallback for non-NFC registers. QR dropped: user wants Apple Pay-style tap UX. |
| Real banking | Not in MVP | Avoids money transmitter licensing complexity |

## Build Phases

Each phase is a small scoped task. Verify it works before moving on. Commit after each.

- [x] **Phase 0**: Flutter scaffold — empty project that builds and launches on emulator
- [ ] **Phase 1**: App shell — bottom nav, empty screens (Wallet, Activity, Profile), Sparely theme
- [ ] **Phase 2**: Wallet UI — port prototype's wallet screen with hardcoded local data
- [ ] **Phase 3**: Firebase Auth — email sign-up/sign-in only
- [ ] **Phase 4**: Firestore ledger — users, transactions, balance updates via Cloud Function
- [ ] **Phase 5**: NFC tap identity — HCE tap token broadcast + code fallback
- [ ] **Phase 6**: Retailer POS — register flow from prototype
- [ ] **Phase 7**: Dashboard + admin — stats, transaction table, settings

## Working Rules

1. One phase at a time — do not skip ahead or combine phases
2. Git commit after every working phase
3. Balance writes go through Cloud Functions, never client-side
4. Ask clarifying questions rather than guessing
5. Match the prototype's visual style (see design tokens above)
6. Keep the CLAUDE.md build phase checklist updated after completing each phase

## Core User Flow (reference)

1. Customer arrives at checkout, pays with cash
2. Register calculates change owed (any amount, e.g. $5.00)
3. Register asks: "Save $5.00 to Sparely?" → customer chooses yes/no
4. If yes, customer taps phone on the register (like Apple Pay)
5. Register reads the tap token (or cashier types the fallback code)
6. Register sends the full change to the customer's Sparely wallet
7. Customer sees "+$5.00" toast on phone, balance updates
8. Next visit: "Apply wallet balance?" → YES → balance reduces purchase

## Database Schema (planned)

**Users**: id, name, email, phone, walletBalance, qrCode, rewardsEarned, createdAt
**Retailers**: id, name, location, employees[], settings (bonusAmount)
**Transactions**: id, retailerId, customerId, purchaseAmount, cashPaid, 
  digitalChange, reward, walletApplied, timestamp

## Customer Incentives

- Digital change bonus: retailer adds a few cents per transaction (e.g. 5¢)
- Funded from retailer's marketing budget
- Makes digital change feel like a reward, not just a replacement
- Future: loyalty programs, cashback campaigns, sponsored products

## Future Features (not in MVP, but keep architecture flexible for)

- POS hardware integrations
- NFC identification
- Apple Pay / Google Pay
- Bank withdrawals
- P2P transfers
- Family wallets
- Digital receipts
- AI analytics
- Fraud detection
- Savings goals
- Investment options

## Business Model Ideas (for context, not for code)

- SaaS subscription for retailers
- POS integration fees
- Loyalty platform licensing
- Sponsored rewards / marketing campaigns
- Retail analytics
- Enterprise API licensing
