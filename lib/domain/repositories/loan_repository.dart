import '../entities/loan.dart';
import '../enums/loan_status.dart';

class DashboardStats {
  const DashboardStats({
    required this.totalClients,
    required this.activeLoans,
    required this.completedLoans,
    required this.overdueLoans,
    required this.totalLoanedAmount,
    required this.totalCollectedAmount,
    required this.pendingFeeAmount,
    required this.outstandingBalance,
  });

  final int totalClients;
  final int activeLoans;
  final int completedLoans;
  final int overdueLoans;
  final double totalLoanedAmount;
  final double totalCollectedAmount;
  final double pendingFeeAmount;
  final double outstandingBalance;
}

enum LoanSortBy { endDate, amount, createdDate }

abstract class LoanRepository {
  Stream<List<Loan>> watchLoans();
  Stream<DashboardStats> watchDashboardStats();
  Future<List<Loan>> getLoans();
  Future<Loan?> getLoanById(int id);
  Future<int> createLoan(Loan loan);
  Future<void> updateLoan(Loan loan);
  Future<void> deleteLoan(int loanId);
  Future<void> refreshLoanStatus(int loanId);
  Future<void> refreshAllLoanStatuses();
  List<Loan> applyFilters({
    required List<Loan> loans,
    String query = '',
    LoanStatus? status,
    LoanSortBy sortBy = LoanSortBy.endDate,
  });
}
