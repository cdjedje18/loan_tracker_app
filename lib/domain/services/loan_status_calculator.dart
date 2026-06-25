import '../enums/loan_status.dart';

class LoanStatusCalculator {
  LoanStatus calculate({
    required double amount,
    required double fee,
    required double paid,
    required DateTime endDate,
    DateTime? now,
  }) {
    final remaining = (amount + fee) - paid;
    if (remaining <= 0) {
      return LoanStatus.completed;
    }

    final current = (now ?? DateTime.now()).toLocal();
    final end = endDate.toLocal();
    final endOfDay = DateTime(end.year, end.month, end.day, 23, 59, 59);

    if (current.isAfter(endOfDay)) {
      return LoanStatus.overdue;
    }

    return LoanStatus.active;
  }
}
