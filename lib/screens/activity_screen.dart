import 'package:flutter/material.dart';

import '../data/mock_wallet.dart';
import '../widgets/transaction_tile.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final t in MockWallet.transactions)
            TransactionTile(transaction: t),
        ],
      ),
    );
  }
}
