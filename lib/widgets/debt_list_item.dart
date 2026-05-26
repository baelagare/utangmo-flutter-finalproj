import 'package:flutter/material.dart';

import '../models/debt.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class DebtListItem extends StatelessWidget {
  const DebtListItem({
    super.key,
    required this.debt,
    required this.onTap,
    required this.onDelete,
    required this.onAddPayment,
    required this.onShowPaymentHistory,
  });

  final Debt debt;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onAddPayment;
  final VoidCallback onShowPaymentHistory;

  @override
  Widget build(BuildContext context) {
    final warning = _DueWarning.fromDebt(debt);

    return Card(
      color: warning.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: warning.borderColor, width: warning.width),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    backgroundColor: const Color(0xFFE5F1EE),
                    foregroundColor: const Color(0xFF176B5D),
                    child: Text(_initialsFor(debt.personName)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          debt.personName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Borrower',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      _StatusBadge(isPaid: debt.isPaid),
                      if (warning.hasWarning) ...<Widget>[
                        const SizedBox(height: 6),
                        _DueBadge(warning: warning),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _BalancePanel(debt: debt),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  _IconLabel(
                    icon: Icons.receipt_long_outlined,
                    text: 'Total ${formatCurrency(debt.amount)}',
                  ),
                  _IconLabel(
                    icon: Icons.savings_outlined,
                    text: 'Paid ${formatCurrency(debt.paidAmountTotal)}',
                  ),
                  _IconLabel(
                    icon: Icons.history_outlined,
                    text: '${debt.payments.length} payment(s)',
                  ),
                  _IconLabel(
                    icon: Icons.event_outlined,
                    text: 'Due ${formatDate(debt.date)}',
                  ),
                ],
              ),
              if (debt.notes.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _NotesBox(notes: debt.notes.trim()),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: debt.isPaid ? null : onAddPayment,
                      icon: Icon(
                        debt.isPaid
                            ? Icons.check_circle_outline
                            : Icons.add_card_outlined,
                      ),
                      label: Text(debt.isPaid ? 'Settled' : 'Add Payment'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Payment History',
                    icon: const Icon(Icons.history_outlined),
                    onPressed: onShowPaymentHistory,
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: onTap,
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    color: const Color(0xFFC94C3A),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _initialsFor(String name) {
    final words = name.trim().split(RegExp(r'\s+'));

    if (words.isEmpty || words.first.isEmpty) {
      return '?';
    }

    if (words.length == 1) {
      return words.first[0].toUpperCase();
    }

    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }
}

class _DueWarning {
  const _DueWarning({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
    required this.width,
  });

  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;
  final double width;

  bool get hasWarning {
    return label.isNotEmpty;
  }

  factory _DueWarning.fromDebt(Debt debt) {
    if (debt.isPaid) {
      return _DueWarning.normal();
    }

    final today = _dateOnly(DateTime.now());
    final dueDate = _dateOnly(debt.date);
    final daysUntilDue = dueDate.difference(today).inDays;

    if (daysUntilDue < 0) {
      return const _DueWarning(
        label: 'Overdue',
        backgroundColor: Color(0xFFFFEFEB),
        borderColor: Color(0xFFC94C3A),
        textColor: Color(0xFF9C3F2E),
        icon: Icons.error_outline,
        width: 1.6,
      );
    }

    if (daysUntilDue == 0) {
      return const _DueWarning(
        label: 'Due today',
        backgroundColor: Color(0xFFFFF2E2),
        borderColor: Color(0xFFE76F51),
        textColor: Color(0xFF9C3F2E),
        icon: Icons.today_outlined,
        width: 1.6,
      );
    }

    if (daysUntilDue <= 3) {
      return const _DueWarning(
        label: 'Due soon',
        backgroundColor: Color(0xFFFFF9E6),
        borderColor: Color(0xFFF0B429),
        textColor: Color(0xFF8A6400),
        icon: Icons.schedule_outlined,
        width: 1.6,
      );
    }

    return _DueWarning.normal();
  }

  factory _DueWarning.normal() {
    return const _DueWarning(
      label: '',
      backgroundColor: Colors.white,
      borderColor: Color(0xFFE1E5DC),
      textColor: Colors.black54,
      icon: Icons.event_outlined,
      width: 1,
    );
  }

  static DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}

class _DueBadge extends StatelessWidget {
  const _DueBadge({required this.warning});

  final _DueWarning warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: warning.borderColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(warning.icon, size: 15, color: warning.textColor),
          const SizedBox(width: 4),
          Text(
            warning.label,
            style: TextStyle(
              color: warning.textColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalancePanel extends StatelessWidget {
  const _BalancePanel({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final balanceColor = debt.isPaid
        ? const Color(0xFF176B5D)
        : const Color(0xFF9C3F2E);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Balance',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.black54,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatCurrency(debt.balance),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: balanceColor,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: debt.paymentProgress,
              backgroundColor: const Color(0xFFE1E5DC),
              color: const Color(0xFF176B5D),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesBox extends StatelessWidget {
  const _NotesBox({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE1E5DC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.note_alt_outlined,
            size: 18,
            color: Color(0xFF176B5D),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              notes,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isPaid});

  final bool isPaid;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isPaid
        ? const Color(0xFFDDEFE7)
        : const Color(0xFFFFE3D8);
    final textColor = isPaid
        ? const Color(0xFF176B5D)
        : const Color(0xFF9C3F2E);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isPaid ? 'Paid' : 'Unpaid',
        style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _IconLabel extends StatelessWidget {
  const _IconLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 18, color: const Color(0xFF176B5D)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
