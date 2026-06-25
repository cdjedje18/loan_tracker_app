class Payment {
  const Payment({
    this.id,
    required this.loan,
    required this.amount,
    required this.date,
  });

  final int? id;
  final int loan;
  final double amount;
  final DateTime date;

  Payment copyWith({int? id, int? loan, double? amount, DateTime? date}) {
    return Payment(
      id: id ?? this.id,
      loan: loan ?? this.loan,
      amount: amount ?? this.amount,
      date: date ?? this.date,
    );
  }
}
