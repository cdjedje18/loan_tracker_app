import '../enums/loan_status.dart';

class Loan {
  const Loan({
    this.id,
    required this.client,
    required this.amount,
    required this.fee,
    required this.startDate,
    required this.endDate,
    required this.status,
  });

  final int? id;
  final int client;
  final double amount;
  final double fee;
  final DateTime startDate;
  final DateTime endDate;
  final LoanStatus status;

  double get totalDue => amount + fee;

  Loan copyWith({
    int? id,
    int? client,
    double? amount,
    double? fee,
    DateTime? startDate,
    DateTime? endDate,
    LoanStatus? status,
  }) {
    return Loan(
      id: id ?? this.id,
      client: client ?? this.client,
      amount: amount ?? this.amount,
      fee: fee ?? this.fee,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
    );
  }
}
