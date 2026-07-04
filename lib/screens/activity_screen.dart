import 'package:flutter/material.dart';

import '../data/wallet_repository.dart';
import '../models/wallet_transaction.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.repository});

  final WalletRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: StreamBuilder<List<WalletTransaction>>(
        stream: repository.watchTransactions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final transactions = snapshot.data ?? const [];
          if (transactions.isEmpty) {
            return const Center(
              child: Text(
                'No transactions yet.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final t in transactions) TransactionTile(transaction: t),
            ],
          );
        },
      ),
    );
  }
}
