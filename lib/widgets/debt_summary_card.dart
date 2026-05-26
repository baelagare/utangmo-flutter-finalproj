import 'package:flutter/material.dart';

import '../models/debt.dart';
import '../utils/currency_formatter.dart';

class DebtSummaryCard extends StatelessWidget {
  const DebtSummaryCard({super.key, required this.debts});

  final List<Debt> debts;

  @override
  Widget build(BuildContext context) {
    final unpaidDebts = debts.where((debt) => !debt.isPaid).toList();
    final totalBalance = debts.fold<double>(
      0,
      (total, debt) => total + debt.balance,
    );
    final totalCollected = debts.fold<double>(
      0,
      (total, debt) => total + debt.paidAmountTotal,
    );
    final totalPaid = debts.length - unpaidDebts.length;

    return Card(
      color: const Color(0xFF176B5D),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Overall Utang',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                formatCurrency(totalBalance),
                key: ValueKey<double>(totalBalance),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _SummaryPill(
                  icon: Icons.warning_amber_rounded,
                  label: '${unpaidDebts.length} unpaid',
                ),
                _SummaryPill(
                  icon: Icons.check_circle_outline,
                  label: '$totalPaid paid',
                ),
                _SummaryPill(
                  icon: Icons.savings_outlined,
                  label: '${formatCurrency(totalCollected)} collected',
                ),
                _SummaryPill(
                  icon: Icons.receipt_long_outlined,
                  label: '${debts.length} total',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
