import '../../domain/entities/loan.dart';
import '../../domain/enums/loan_status.dart';

class LoanModel extends Loan {
  const LoanModel({
    super.id,
    required super.client,
    required super.amount,
    required super.fee,
    required super.startDate,
    required super.endDate,
    required super.status,
  });

  factory LoanModel.fromMap(Map<String, Object?> map) {
    return LoanModel(
      id: map['id'] as int,
      client: (map['client'] as num).toInt(),
      amount: ((map['amount'] as num?) ?? 0).toDouble(),
      fee: ((map['fee'] as num?) ?? 0).toDouble(),
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      status: LoanStatusX.fromDb((map['status'] as String?) ?? 'ACTIVE'),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'client': client,
      'amount': amount,
      'fee': fee,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'status': status.dbValue,
    };
  }

  factory LoanModel.fromEntity(Loan loan) {
    return LoanModel(
      id: loan.id,
      client: loan.client,
      amount: loan.amount,
      fee: loan.fee,
      startDate: loan.startDate,
      endDate: loan.endDate,
      status: loan.status,
    );
  }
}
