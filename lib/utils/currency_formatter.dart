String formatCurrency(double amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final pesos = parts.first;
  final centavos = parts.last;
  final buffer = StringBuffer();

  for (var index = 0; index < pesos.length; index++) {
    final positionFromEnd = pesos.length - index;
    buffer.write(pesos[index]);

    if (positionFromEnd > 1 && positionFromEnd % 3 == 1) {
      buffer.write(',');
    }
  }

  return 'PHP ${buffer.toString()}.$centavos';
}
