class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.amount,
    required this.date,
    this.notes = '',
  });

  final String id;
  final double amount;
  final DateTime date;
  final String notes;

  static String createId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }
}
