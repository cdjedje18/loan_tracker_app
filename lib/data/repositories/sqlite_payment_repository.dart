import 'dart:async';

import '../../core/database/app_database.dart';
import '../../domain/entities/payment.dart';
import '../../domain/enums/loan_status.dart';
import '../../domain/repositories/payment_repository.dart';
import '../../domain/services/loan_status_calculator.dart';
import '../models/payment_model.dart';

class SqlitePaymentRepository implements PaymentRepository {
  SqlitePaymentRepository(this._database, this._calculator);

  final AppDatabase _database;
  final LoanStatusCalculator _calculator;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Payment>> watchPaymentsByLoan(int loanId) async* {
    yield await getPaymentsByLoan(loanId);
    yield* _changes.stream.asyncMap((_) => getPaymentsByLoan(loanId));
  }

  @override
  Future<List<Payment>> getPaymentsByLoan(int loanId) async {
    final db = await _database.database;
    final rows = await db.query(
      'payment',
      where: 'loan = ?',
      whereArgs: [loanId],
      orderBy: 'date DESC',
    );
    return rows.map(PaymentModel.fromMap).toList();
  }

  @override
  Future<int> createPayment(Payment payment) async {
    final db = await _database.database;

    final loanRows = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [payment.loan],
      limit: 1,
    );
    if (loanRows.isEmpty) {
      throw StateError('Loan not found');
    }

    final loan = loanRows.first;
    final totalDue =
        ((loan['amount'] as num?) ?? 0).toDouble() +
        ((loan['fee'] as num?) ?? 0).toDouble();
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS paid FROM payment WHERE loan = ?',
      [payment.loan],
    );
    final paid = ((rows.first['paid'] as num?) ?? 0).toDouble();
    final remaining = totalDue - paid;

    if (payment.amount > remaining) {
      throw StateError('Payment amount cannot exceed remaining balance');
    }

    final model = PaymentModel.fromEntity(payment);
    final id = await db.insert('payment', model.toMap()..remove('id'));

    await _recalculateLoan(payment.loan);
    _changes.add(null);
    return id;
  }

  @override
  Future<void> updatePayment(Payment payment) async {
    final db = await _database.database;

    await db.update(
      'payment',
      PaymentModel.fromEntity(payment).toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [payment.id],
    );

    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS paid FROM payment WHERE loan = ?',
      [payment.loan],
    );

    final paid = ((rows.first['paid'] as num?) ?? 0).toDouble();
    final loanRows = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [payment.loan],
      limit: 1,
    );
    if (loanRows.isNotEmpty) {
      final total =
          ((loanRows.first['amount'] as num?) ?? 0).toDouble() +
          ((loanRows.first['fee'] as num?) ?? 0).toDouble();
      if (paid > total + 0.00001) {
        throw StateError('Total payments cannot exceed loan total amount');
      }
    }

    await _recalculateLoan(payment.loan);
    _changes.add(null);
  }

  @override
  Future<void> deletePayment(int paymentId, int loanId) async {
    final db = await _database.database;
    await db.delete('payment', where: 'id = ?', whereArgs: [paymentId]);
    await _recalculateLoan(loanId);
    _changes.add(null);
  }

  Future<void> _recalculateLoan(int loanId) async {
    final db = await _database.database;
    final loanRows = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [loanId],
      limit: 1,
    );
    if (loanRows.isEmpty) {
      return;
    }

    final loan = loanRows.first;
    final amount = ((loan['amount'] as num?) ?? 0).toDouble();
    final fee = ((loan['fee'] as num?) ?? 0).toDouble();
    final endDate = DateTime.parse(loan['end_date'] as String);

    final paymentRows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS paid FROM payment WHERE loan = ?',
      [loanId],
    );
    final paid = ((paymentRows.first['paid'] as num?) ?? 0).toDouble();
    final status = _calculator.calculate(
      amount: amount,
      fee: fee,
      paid: paid,
      endDate: endDate,
    );

    await db.update(
      'loan',
      {'status': status.dbValue},
      where: 'id = ?',
      whereArgs: [loanId],
    );
  }
}
