import 'package:flutter/material.dart';

import '../models/wallet_transaction.dart';
import '../theme/app_theme.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction});

  final WalletTransaction transaction;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final received = transaction.type == TransactionType.changeReceived;
    final t = transaction.timestamp;
    final date = '${_months[t.month - 1]} ${t.day}';
    final sign = received ? '+' : '-';
    final amount = (transaction.amountCents / 100).toStringAsFixed(2);
    final reward = (transaction.rewardCents / 100).toStringAsFixed(2);
    final amountColor =
        received ? AppColors.accentEmerald : AppColors.textPrimary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: received
                  ? AppColors.accentEmerald.withValues(alpha: 0.12)
                  : AppColors.primaryBlue.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              received
                  ? Icons.arrow_downward_rounded
                  : Icons.shopping_bag_outlined,
              size: 20,
              color:
                  received ? AppColors.accentEmerald : AppColors.primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.merchant,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  received ? 'Digital change · $date' : 'Balance applied · $date',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$sign\$$amount',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
              if (transaction.rewardCents > 0) ...[
                const SizedBox(height: 2),
                Text(
                  '+\$$reward bonus',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.accentEmerald,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
