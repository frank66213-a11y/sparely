import 'package:flutter/material.dart';

import 'data/wallet_repository.dart';
import 'screens/activity_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/wallet_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.repository});

  /// Injectable for widget tests; defaults to the Firestore-backed
  /// repository in the real app.
  final WalletRepository? repository;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  late final WalletRepository _repository =
      widget.repository ?? FirestoreWalletRepository();

  @override
  Widget build(BuildContext context) {
    final screens = [
      WalletScreen(repository: _repository),
      ActivityScreen(repository: _repository),
      ProfileScreen(repository: _repository),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            key: Key('nav-wallet'),
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Wallet',
          ),
          NavigationDestination(
            key: Key('nav-activity'),
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Activity',
          ),
          NavigationDestination(
            key: Key('nav-profile'),
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
