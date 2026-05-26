import 'payment_record.dart';

class Debt {
  const Debt({
    required this.id,
    required this.personName,
    required this.amount,
    required this.date,
    required this.payments,
    this.notes = '',
  });

  final String id;
  final String personName;
  final double amount;
  final DateTime date;
  final List<PaymentRecord> payments;
  final String notes;

  double get paidAmountTotal {
    final totalPaid = payments.fold<double>(
      0,
      (total, payment) => total + payment.amount,
    );

    if (totalPaid > amount) {
      return amount;
    }

    return totalPaid;
  }

  double get balance {
    return amount - paidAmountTotal;
  }

  double get paymentProgress {
    if (amount <= 0) {
      return 0;
    }

    return paidAmountTotal / amount;
  }

  bool get isPaid {
    return balance <= 0;
  }

  static String createId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }

  String get statusLabel {
    return isPaid ? 'Paid' : 'Unpaid';
  }

  Debt copyWith({
    String? id,
    String? personName,
    double? amount,
    DateTime? date,
    List<PaymentRecord>? payments,
    String? notes,
  }) {
    return Debt(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      payments: payments ?? this.payments,
      notes: notes ?? this.notes,
    );
  }
}
