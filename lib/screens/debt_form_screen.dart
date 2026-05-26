import 'package:flutter/material.dart';

import '../models/debt.dart';
import '../models/payment_record.dart';
import '../utils/date_formatter.dart';

class DebtFormScreen extends StatefulWidget {
  const DebtFormScreen({super.key, this.debt});

  final Debt? debt;

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _paidAmountController;
  late final TextEditingController _dateController;
  late final TextEditingController _notesController;
  late DateTime _selectedDate;

  bool get _isEditing {
    return widget.debt != null;
  }

  @override
  void initState() {
    super.initState();

    final debt = widget.debt;
    _selectedDate = debt?.date ?? DateTime.now();
    _nameController = TextEditingController(text: debt?.personName ?? '');
    _amountController = TextEditingController(
      text: debt == null ? '' : debt.amount.toStringAsFixed(2),
    );
    _paidAmountController = TextEditingController(text: debt == null ? '' : '');
    _dateController = TextEditingController(text: formatDate(_selectedDate));
    _notesController = TextEditingController(text: debt?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _paidAmountController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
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

  void _saveDebt() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amountText = _amountController.text.trim().replaceAll(',', '');
    final paidAmountText = _paidAmountController.text.trim().replaceAll(
      ',',
      '',
    );
    final savedDebt = Debt(
      id: widget.debt?.id ?? Debt.createId(),
      personName: _nameController.text.trim(),
      amount: double.parse(amountText),
      date: _selectedDate,
      payments: _paymentsForSavedDebt(paidAmountText),
      notes: _notesController.text.trim(),
    );

    Navigator.pop(context, savedDebt);
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEditing ? 'Edit Utang' : 'Add Utang';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: <Widget>[
              _FormHeader(isEditing: _isEditing),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Enter customer name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: _validateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Total utang',
                  hintText: '0.00',
                  prefixText: 'PHP ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: _validateAmount,
              ),
              const SizedBox(height: 12),
              if (!_isEditing) ...<Widget>[
                TextFormField(
                  controller: _paidAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Initial payment (optional)',
                    hintText: '0.00',
                    prefixText: 'PHP ',
                    prefixIcon: Icon(Icons.savings_outlined),
                  ),
                  validator: _validatePaidAmount,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _dateController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Due date',
                  prefixIcon: Icon(Icons.event_outlined),
                  suffixIcon: Icon(Icons.calendar_month_outlined),
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Example: canned goods, rice, or reminder',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saveDebt,
                icon: const Icon(Icons.save_outlined),
                label: Text(_isEditing ? 'Save Changes' : 'Create Record'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name is required';
    }

    if (value.trim().length < 2) {
      return 'Name is too short';
    }

    return null;
  }

  String? _validateAmount(String? value) {
    final amountText = value?.trim().replaceAll(',', '') ?? '';
    final amount = double.tryParse(amountText);

    if (amountText.isEmpty) {
      return 'Amount is required';
    }

    if (amount == null || amount <= 0) {
      return 'Enter an amount greater than zero';
    }

    return null;
  }

  String? _validatePaidAmount(String? value) {
    final paidAmountText = value?.trim().replaceAll(',', '') ?? '';

    if (paidAmountText.isEmpty) {
      return null;
    }

    final paidAmount = double.tryParse(paidAmountText);
    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );

    if (paidAmount == null || paidAmount < 0) {
      return 'Enter zero or a valid payment amount';
    }

    if (amount != null && paidAmount > amount) {
      return 'Paid amount cannot be bigger than total utang';
    }

    return null;
  }

  List<PaymentRecord> _paymentsForSavedDebt(String paidAmountText) {
    if (_isEditing) {
      return widget.debt?.payments ?? <PaymentRecord>[];
    }

    if (paidAmountText.isEmpty) {
      return <PaymentRecord>[];
    }

    return <PaymentRecord>[
      PaymentRecord(
        id: PaymentRecord.createId(),
        amount: double.parse(paidAmountText),
        date: DateTime.now(),
        notes: 'Initial payment',
      ),
    ];
  }
}

class _FormHeader extends StatelessWidget {
  const _FormHeader({required this.isEditing});

  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F1EE),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            backgroundColor: const Color(0xFF176B5D),
            foregroundColor: Colors.white,
            child: Icon(isEditing ? Icons.edit_outlined : Icons.add),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isEditing ? 'Update Utang Record' : 'New Utang Record',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
