import '../../domain/entities/payment.dart';

class PaymentModel extends Payment {
  const PaymentModel({
    super.id,
    required super.loan,
    required super.amount,
    required super.date,
  });

  factory PaymentModel.fromMap(Map<String, Object?> map) {
    return PaymentModel(
      id: map['id'] as int,
      loan: map['loan'] as int,
      amount: ((map['amount'] as num?) ?? 0).toDouble(),
      date: DateTime.parse(map['date'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'loan': loan,
      'amount': amount,
      'date': date.toIso8601String(),
    };
  }

  factory PaymentModel.fromEntity(Payment payment) {
    return PaymentModel(
      id: payment.id,
      loan: payment.loan,
      amount: payment.amount,
      date: payment.date,
    );
  }
}
