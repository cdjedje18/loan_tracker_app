import '../entities/payment.dart';

abstract class PaymentRepository {
  Stream<List<Payment>> watchPaymentsByLoan(int loanId);
  Future<List<Payment>> getPaymentsByLoan(int loanId);
  Future<int> createPayment(Payment payment);
  Future<void> updatePayment(Payment payment);
  Future<void> deletePayment(int paymentId, int loanId);
}
