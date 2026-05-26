import 'package:flutter/material.dart';

import '../models/debt.dart';
import '../models/payment_record.dart';
import '../services/debt_storage_service.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';
import '../widgets/debt_list_item.dart';
import '../widgets/debt_summary_card.dart';
import '../widgets/empty_state.dart';
import 'debt_form_screen.dart';

enum _DebtFilter { all, unpaid, paid }

class DebtListScreen extends StatefulWidget {
  const DebtListScreen({super.key, this.storageService});

  final DebtStorageService? storageService;

  @override
  State<DebtListScreen> createState() => _DebtListScreenState();
}

class _DebtListScreenState extends State<DebtListScreen> {
  late final DebtStorageService _storageService;
  late Future<List<Debt>> _debtsFuture;
  var _selectedFilter = _DebtFilter.all;
  var _isBusy = false;

  @override
  void initState() {
    super.initState();
    _storageService = widget.storageService ?? DebtStorageService();
    _debtsFuture = _storageService.loadDebts();
  }

  Future<void> _refreshDebts() async {
    final refreshedDebts = _storageService.loadDebts();
    setState(() {
      _debtsFuture = refreshedDebts;
    });

    await refreshedDebts;
  }

  Future<void> _openDebtForm({Debt? debt}) async {
    final savedDebt = await Navigator.push<Debt>(
      context,
      MaterialPageRoute<Debt>(builder: (context) => DebtFormScreen(debt: debt)),
    );

    if (!mounted || savedDebt == null) {
      return;
    }

    if (debt == null) {
      await _runCrudAction(
        action: () => _storageService.addDebt(savedDebt),
        successMessage: 'Debt record added',
      );
    } else {
      await _runCrudAction(
        action: () => _storageService.updateDebt(savedDebt),
        successMessage: 'Debt record updated',
      );
    }
  }

  Future<void> _addPayment(Debt debt) async {
    final payment = await showDialog<PaymentRecord>(
      context: context,
      builder: (context) => _PaymentDialog(debt: debt),
    );

    if (!mounted || payment == null) {
      return;
    }

    await _runCrudAction(
      action: () => _storageService.updateDebt(
        debt.copyWith(payments: <PaymentRecord>[...debt.payments, payment]),
      ),
      successMessage: 'Payment recorded. Balance updated.',
    );
  }

  Future<void> _showPaymentHistory(Debt debt) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _PaymentHistoryDialog(debt: debt),
    );
  }

  Future<void> _deleteDebt(Debt debt) async {
    final shouldDelete = await _confirmDelete(debt);

    if (!mounted || !shouldDelete) {
      return;
    }

    await _runCrudAction(
      action: () => _storageService.deleteDebt(debt.id),
      successMessage: 'Debt record deleted',
    );
  }

  Future<bool> _confirmDelete(Debt debt) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete record?'),
          content: Text('Remove ${debt.personName} from your utang list?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFC94C3A),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> _runCrudAction({
    required Future<List<Debt>> Function() action,
    required String successMessage,
  }) async {
    setState(() {
      _isBusy = true;
    });

    try {
      final updatedDebts = await action();

      if (!mounted) {
        return;
      }

      setState(() {
        _debtsFuture = Future<List<Debt>>.value(updatedDebts);
        _isBusy = false;
      });
      _showSnackBar(successMessage);
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isBusy = false;
      });
      _showSnackBar('Action failed. Please try again.');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _ColorfulAppTitle(),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _isBusy ? null : _refreshDebts,
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            FutureBuilder<List<Debt>>(
              future: _debtsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _ErrorState(onRetry: _refreshDebts);
                }

                final debts = snapshot.data ?? <Debt>[];
                return _DebtListBody(
                  debts: debts,
                  selectedFilter: _selectedFilter,
                  onFilterChanged: (filter) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                  onRefresh: _refreshDebts,
                  onEdit: (debt) => _openDebtForm(debt: debt),
                  onDelete: _deleteDebt,
                  onAddPayment: _addPayment,
                  onShowPaymentHistory: _showPaymentHistory,
                  onConfirmDelete: _confirmDelete,
                  onSwipeDelete: (debt) {
                    return _runCrudAction(
                      action: () => _storageService.deleteDebt(debt.id),
                      successMessage: 'Debt record deleted',
                    );
                  },
                );
              },
            ),
            if (_isBusy)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 3),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isBusy ? null : () => _openDebtForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Utang'),
      ),
    );
  }
}

class _DebtListBody extends StatelessWidget {
  const _DebtListBody({
    required this.debts,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
    required this.onAddPayment,
    required this.onShowPaymentHistory,
    required this.onConfirmDelete,
    required this.onSwipeDelete,
  });

  final List<Debt> debts;
  final _DebtFilter selectedFilter;
  final ValueChanged<_DebtFilter> onFilterChanged;
  final Future<void> Function() onRefresh;
  final ValueChanged<Debt> onEdit;
  final ValueChanged<Debt> onDelete;
  final ValueChanged<Debt> onAddPayment;
  final ValueChanged<Debt> onShowPaymentHistory;
  final Future<bool> Function(Debt debt) onConfirmDelete;
  final Future<void> Function(Debt debt) onSwipeDelete;

  @override
  Widget build(BuildContext context) {
    final visibleDebts = _filteredDebts();
    final listChildren = <Widget>[
      DebtSummaryCard(debts: debts),
      _FilterChips(
        debts: debts,
        selectedFilter: selectedFilter,
        onFilterChanged: onFilterChanged,
      ),
      if (debts.isEmpty)
        const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No utang yet',
          message: 'Start with one record and build your tracker from there.',
        )
      else if (visibleDebts.isEmpty)
        const EmptyState(
          icon: Icons.filter_alt_off_outlined,
          title: 'Nothing in this view',
          message: 'Choose another status filter to see more records.',
        )
      else
        ...visibleDebts.map((debt) {
          return Dismissible(
            key: ValueKey<String>(debt.id),
            direction: DismissDirection.endToStart,
            background: const _DeleteBackground(),
            confirmDismiss: (direction) async {
              final shouldDelete = await onConfirmDelete(debt);
              if (shouldDelete) {
                await onSwipeDelete(debt);
              }

              return false;
            },
            child: DebtListItem(
              debt: debt,
              onTap: () => onEdit(debt),
              onDelete: () => onDelete(debt),
              onAddPayment: () => onAddPayment(debt),
              onShowPaymentHistory: () => onShowPaymentHistory(debt),
            ),
          );
        }),
    ];

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: listChildren.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: listChildren[index],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Debt> _filteredDebts() {
    switch (selectedFilter) {
      case _DebtFilter.unpaid:
        return debts.where((debt) => !debt.isPaid).toList();
      case _DebtFilter.paid:
        return debts.where((debt) => debt.isPaid).toList();
      case _DebtFilter.all:
        return debts;
    }
  }
}

class _ColorfulAppTitle extends StatelessWidget {
  const _ColorfulAppTitle();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'UtangMo!',
      child: RichText(
        text: TextSpan(
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          children: const <TextSpan>[
            TextSpan(
              text: 'Utang',
              style: TextStyle(color: Color(0xFF176B5D)),
            ),
            TextSpan(
              text: 'Mo',
              style: TextStyle(color: Color(0xFFE76F51)),
            ),
            TextSpan(
              text: '!',
              style: TextStyle(color: Color(0xFFF0B429)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({required this.debt});

  final Debt debt;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _paymentController = TextEditingController();
  final _dateController = TextEditingController();
  final _notesController = TextEditingController();
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _dateController.text = formatDate(_selectedDate);
  }

  @override
  void dispose() {
    _paymentController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPaymentDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
    );

    if (!mounted || pickedDate == null) {
      return;
    }

    setState(() {
      _selectedDate = pickedDate;
      _dateController.text = formatDate(pickedDate);
    });
  }

  void _savePayment() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final paymentText = _paymentController.text.trim().replaceAll(',', '');
    Navigator.pop(
      context,
      PaymentRecord(
        id: PaymentRecord.createId(),
        amount: double.parse(paymentText),
        date: _selectedDate,
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add payment'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Current balance: ${formatCurrency(widget.debt.balance)}'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _paymentController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Payment amount',
                    hintText: '0.00',
                    prefixText: 'PHP ',
                    prefixIcon: Icon(Icons.add_card_outlined),
                  ),
                  validator: _validatePayment,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _dateController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Payment date',
                    prefixIcon: Icon(Icons.event_outlined),
                    suffixIcon: Icon(Icons.calendar_month_outlined),
                  ),
                  onTap: _pickPaymentDate,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Payment note (optional)',
                    hintText: 'Example: cash payment',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _savePayment,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save Payment'),
        ),
      ],
    );
  }

  String? _validatePayment(String? value) {
    final paymentText = value?.trim().replaceAll(',', '') ?? '';
    final payment = double.tryParse(paymentText);

    if (paymentText.isEmpty) {
      return 'Payment amount is required';
    }

    if (payment == null || payment <= 0) {
      return 'Enter an amount greater than zero';
    }

    if (payment > widget.debt.balance) {
      return 'Payment cannot be bigger than the balance';
    }

    return null;
  }
}

class _PaymentHistoryDialog extends StatelessWidget {
  const _PaymentHistoryDialog({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${debt.personName} payments'),
      content: SizedBox(
        width: 420,
        child: debt.payments.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No payments recorded yet.'),
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: debt.payments.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final payment = debt.payments[index];

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE5F1EE),
                      foregroundColor: Color(0xFF176B5D),
                      child: Icon(Icons.payments_outlined),
                    ),
                    title: Text(
                      formatCurrency(payment.amount),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      payment.notes.trim().isEmpty
                          ? formatDate(payment.date)
                          : '${formatDate(payment.date)} - ${payment.notes}',
                    ),
                  );
                },
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.debts,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  final List<Debt> debts;
  final _DebtFilter selectedFilter;
  final ValueChanged<_DebtFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _DebtFilter.values.map((filter) {
        final isSelected = selectedFilter == filter;

        return ChoiceChip(
          label: Text(_labelFor(filter)),
          avatar: Icon(_iconFor(filter), size: 18),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              onFilterChanged(filter);
            }
          },
        );
      }).toList(),
    );
  }

  String _labelFor(_DebtFilter filter) {
    switch (filter) {
      case _DebtFilter.all:
        return 'All (${debts.length})';
      case _DebtFilter.unpaid:
        return 'Unpaid (${debts.where((debt) => !debt.isPaid).length})';
      case _DebtFilter.paid:
        return 'Paid (${debts.where((debt) => debt.isPaid).length})';
    }
  }

  IconData _iconFor(_DebtFilter filter) {
    switch (filter) {
      case _DebtFilter.all:
        return Icons.list_alt_outlined;
      case _DebtFilter.unpaid:
        return Icons.pending_actions_outlined;
      case _DebtFilter.paid:
        return Icons.check_circle_outline;
    }
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFC94C3A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.delete_outline, color: Colors.white),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, color: Color(0xFFC94C3A), size: 48),
            const SizedBox(height: 12),
            Text(
              'Could not load records',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
