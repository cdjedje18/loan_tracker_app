import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/entities/loan.dart';
import '../../domain/enums/loan_status.dart';
import '../../domain/repositories/loan_repository.dart';
import '../../domain/services/loan_status_calculator.dart';
import '../models/loan_model.dart';

class SqliteLoanRepository implements LoanRepository {
  SqliteLoanRepository(this._database, this._calculator);

  final AppDatabase _database;
  final LoanStatusCalculator _calculator;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Loan>> watchLoans() async* {
    yield await getLoans();
    yield* _changes.stream.asyncMap((_) => getLoans());
  }

  @override
  Stream<DashboardStats> watchDashboardStats() async* {
    yield await _getDashboardStats();
    yield* _changes.stream.asyncMap((_) => _getDashboardStats());
  }

  @override
  Future<List<Loan>> getLoans() async {
    final db = await _database.database;
    final rows = await db.query('loan', orderBy: 'start_date DESC');
    return rows.map(LoanModel.fromMap).toList();
  }

  @override
  Future<Loan?> getLoanById(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return LoanModel.fromMap(rows.first);
  }

  @override
  Future<int> createLoan(Loan loan) async {
    final db = await _database.database;
    final paid = 0.0;
    final status = _calculator.calculate(
      amount: loan.amount,
      fee: loan.fee,
      paid: paid,
      endDate: loan.endDate,
    );

    final model = LoanModel.fromEntity(
      Loan(
        id: loan.id,
        client: loan.client,
        amount: loan.amount,
        fee: loan.fee,
        startDate: loan.startDate,
        endDate: loan.endDate,
        status: status,
      ),
    );

    final id = await db.insert('loan', model.toMap()..remove('id'));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> updateLoan(Loan loan) async {
    final db = await _database.database;
    if (loan.id == null) {
      return;
    }

    final paid = await _getPaidAmount(db, loan.id!);
    final nextStatus = _calculator.calculate(
      amount: loan.amount,
      fee: loan.fee,
      paid: paid,
      endDate: loan.endDate,
    );

    final model = LoanModel.fromEntity(
      Loan(
        id: loan.id,
        client: loan.client,
        amount: loan.amount,
        fee: loan.fee,
        startDate: loan.startDate,
        endDate: loan.endDate,
        status: nextStatus,
      ),
    );

    await db.update(
      'loan',
      model.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [loan.id],
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteLoan(int loanId) async {
    final db = await _database.database;
    await db.delete('loan', where: 'id = ?', whereArgs: [loanId]);
    _changes.add(null);
  }

  @override
  Future<void> refreshLoanStatus(int loanId) async {
    final db = await _database.database;
    final loan = await getLoanById(loanId);
    if (loan == null) {
      return;
    }

    final paid = await _getPaidAmount(db, loanId);
    final nextStatus = _calculator.calculate(
      amount: loan.amount,
      fee: loan.fee,
      paid: paid,
      endDate: loan.endDate,
    );

    await db.update(
      'loan',
      {'status': nextStatus.dbValue},
      where: 'id = ?',
      whereArgs: [loanId],
    );
    _changes.add(null);
  }

  @override
  Future<void> refreshAllLoanStatuses() async {
    final db = await _database.database;
    final loans = await getLoans();

    final batch = db.batch();
    for (final loan in loans) {
      final paid = await _getPaidAmount(db, loan.id ?? -1);
      final nextStatus = _calculator.calculate(
        amount: loan.amount,
        fee: loan.fee,
        paid: paid,
        endDate: loan.endDate,
      );
      batch.update(
        'loan',
        {'status': nextStatus.dbValue},
        where: 'id = ?',
        whereArgs: [loan.id],
      );
    }
    await batch.commit(noResult: true);
    _changes.add(null);
  }

  @override
  List<Loan> applyFilters({
    required List<Loan> loans,
    String query = '',
    LoanStatus? status,
    LoanSortBy sortBy = LoanSortBy.endDate,
  }) {
    final q = query.trim().toLowerCase();
    var filtered = loans.where((loan) {
      final loanId = (loan.id ?? 0).toString();
      final clientId = loan.client.toString();

      final statusOk = status == null || loan.status == status;
      final queryOk =
          q.isEmpty ||
          loanId.contains(q) ||
          clientId.contains(q) ||
          loan.amount.toStringAsFixed(0).contains(q) ||
          loan.fee.toStringAsFixed(0).contains(q);
      return statusOk && queryOk;
    }).toList();

    filtered.sort((a, b) {
      switch (sortBy) {
        case LoanSortBy.amount:
          return b.amount.compareTo(a.amount);
        case LoanSortBy.createdDate:
          return b.startDate.compareTo(a.startDate);
        case LoanSortBy.endDate:
          return a.endDate.compareTo(b.endDate);
      }
    });

    return filtered;
  }

  Future<DashboardStats> _getDashboardStats() async {
    final db = await _database.database;

    final clientCountRow = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM client',
    );
    final loanStatusRows = await db.rawQuery(
      'SELECT status, COUNT(*) AS count FROM loan GROUP BY status',
    );
    final totalLoanedRow = await db.rawQuery(
      'SELECT COALESCE(SUM(amount + fee), 0) AS amount FROM loan',
    );
    final pendingFeeRow = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(fee), 0) AS amount
      FROM loan
      WHERE status != ?
      ''',
      [LoanStatus.completed.dbValue],
    );
    final collectedRow = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS amount FROM payment',
    );

    int active = 0;
    int completed = 0;
    int overdue = 0;

    for (final row in loanStatusRows) {
      final value = LoanStatusX.fromDb((row['status'] as String?) ?? 'ACTIVE');
      final count = ((row['count'] as num?) ?? 0).toInt();
      switch (value) {
        case LoanStatus.active:
          active = count;
        case LoanStatus.completed:
          completed = count;
        case LoanStatus.overdue:
          overdue = count;
      }
    }

    return DashboardStats(
      totalClients: ((clientCountRow.first['count'] as num?) ?? 0).toInt(),
      activeLoans: active,
      completedLoans: completed,
      overdueLoans: overdue,
      totalLoanedAmount: ((totalLoanedRow.first['amount'] as num?) ?? 0)
          .toDouble(),
      totalCollectedAmount: ((collectedRow.first['amount'] as num?) ?? 0)
          .toDouble(),
      pendingFeeAmount: ((pendingFeeRow.first['amount'] as num?) ?? 0)
          .toDouble(),
      outstandingBalance:
          (((totalLoanedRow.first['amount'] as num?) ?? 0).toDouble() -
                  ((collectedRow.first['amount'] as num?) ?? 0).toDouble())
              .clamp(0, double.infinity)
              .toDouble(),
    );
  }

  Future<double> _getPaidAmount(Database db, int loanId) async {
    if (loanId < 0) {
      return 0;
    }
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS paid FROM payment WHERE loan = ?',
      [loanId],
    );
    return ((rows.first['paid'] as num?) ?? 0).toDouble();
  }
}
