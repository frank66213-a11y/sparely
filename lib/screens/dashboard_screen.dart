import 'package:flutter/material.dart';

import '../data/wallet_repository.dart';
import '../models/retailer_profile.dart';
import '../models/wallet_transaction.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';

/// The retailer's view of their store (prototype's dashboard): KPI
/// cards, change issued over the last week, the configurable
/// digital-change bonus, and recent sales.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.repository});

  final WalletRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Store dashboard')),
      body: StreamBuilder<RetailerProfile?>(
        stream: repository.watchRetailerProfile(),
        builder: (context, profileSnap) {
          final profile = profileSnap.data;
          if (profile == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<List<WalletTransaction>>(
            stream: repository.watchSales(),
            builder: (context, salesSnap) {
              final sales = salesSnap.data ?? const <WalletTransaction>[];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    profile.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _KpiGrid(sales: sales),
                  const SizedBox(height: 24),
                  const _SectionLabel('Change issued — last 7 days'),
                  _WeekChart(sales: sales),
                  const SizedBox(height: 24),
                  const _SectionLabel('Digital change bonus'),
                  _BonusCard(
                    key: const Key('bonus-card'),
                    bonusCents: profile.bonusCents,
                    onSave: (cents) async {
                      try {
                        await repository.updateBonus(cents);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.accentEmerald,
                              content: Text(
                                  'Bonus updated to ${dollars(cents)}'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFFB91C1C),
                              content: Text('$e'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  const _SectionLabel('Recent sales'),
                  if (sales.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No Sparely sales yet — run the register!',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    for (final sale in sales.take(20)) _SaleRow(sale: sale),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.sales});

  final List<WalletTransaction> sales;

  @override
  Widget build(BuildContext context) {
    final changeIssued =
        sales.fold(0, (sum, sale) => sum + sale.amountCents);
    final rewards = sales.fold(0, (sum, sale) => sum + sale.rewardCents);
    final customers = sales.map((sale) => sale.customerId).toSet().length;

    Widget kpi(String label, String value, IconData icon, Color color) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(children: [
          kpi('Change issued', dollars(changeIssued),
              Icons.attach_money_rounded, AppColors.primaryBlue),
          const SizedBox(width: 10),
          kpi('Transactions', '${sales.length}',
              Icons.receipt_long_rounded, AppColors.primaryBlue),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          kpi('Rewards given', dollars(rewards),
              Icons.card_giftcard_rounded, AppColors.accentEmerald),
          const SizedBox(width: 10),
          kpi('Customers', '$customers', Icons.people_alt_rounded,
              AppColors.accentEmerald),
        ]),
      ],
    );
  }
}

/// Seven bars of daily change issued, today rightmost. Hand-rolled
/// with plain boxes — no chart dependency for one mini bar chart.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.sales});

  final List<WalletTransaction> sales;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    final totals = [
      for (final day in days)
        sales
            .where((sale) =>
                sale.timestamp.year == day.year &&
                sale.timestamp.month == day.month &&
                sale.timestamp.day == day.day)
            .fold(0, (sum, sale) => sum + sale.amountCents),
    ];
    final max = totals.fold(0, (a, b) => a > b ? a : b);
    const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 120,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (totals[i] > 0)
                      Text(
                        dollars(totals[i]),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 2),
                    Container(
                      height: max == 0 ? 2 : 6 + 70 * (totals[i] / max),
                      decoration: BoxDecoration(
                        color: totals[i] > 0
                            ? AppColors.primaryBlue
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      weekdayLetters[days[i].weekday - 1],
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BonusCard extends StatefulWidget {
  const _BonusCard({super.key, required this.bonusCents, required this.onSave});

  final int bonusCents;
  final Future<void> Function(int cents) onSave;

  @override
  State<_BonusCard> createState() => _BonusCardState();
}

class _BonusCardState extends State<_BonusCard> {
  late int _cents = widget.bonusCents;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Added to every digital-change transaction, funded by you.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          Row(
            children: [
              Expanded(
                child: Slider(
                  key: const Key('bonus-slider'),
                  value: _cents.toDouble(),
                  min: 0,
                  max: 25,
                  divisions: 25,
                  activeColor: AppColors.accentEmerald,
                  label: '$_cents¢',
                  onChanged: (value) =>
                      setState(() => _cents = value.round()),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '$_cents¢',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const Key('bonus-save'),
              onPressed: _saving || _cents == widget.bonusCents
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      await widget.onSave(_cents);
                      if (mounted) setState(() => _saving = false);
                    },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accentEmerald,
              ),
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale});

  final WalletTransaction sale;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final t = sale.timestamp;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Purchase ${dollars(sale.purchaseCents)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${_months[t.month - 1]} ${t.day} · '
                  '${t.hour.toString().padLeft(2, '0')}:'
                  '${t.minute.toString().padLeft(2, '0')}',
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
                '+${dollars(sale.amountCents)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentEmerald,
                ),
              ),
              if (sale.rewardCents > 0)
                Text(
                  '+${dollars(sale.rewardCents)} bonus',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.accentEmerald,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
