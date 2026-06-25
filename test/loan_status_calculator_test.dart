import 'package:flutter_test/flutter_test.dart';
import 'package:loan_tracker/domain/enums/loan_status.dart';
import 'package:loan_tracker/domain/services/loan_status_calculator.dart';

void main() {
  group('LoanStatusCalculator', () {
    final calculator = LoanStatusCalculator();

    test('returns completed when paid covers amount plus fee', () {
      final status = calculator.calculate(
        amount: 1000,
        fee: 200,
        paid: 1200,
        endDate: DateTime(2026, 1, 1),
        now: DateTime(2025, 12, 31),
      );

      expect(status, LoanStatus.completed);
    });

    test('returns overdue when past end date and still has balance', () {
      final status = calculator.calculate(
        amount: 1000,
        fee: 100,
        paid: 200,
        endDate: DateTime(2025, 4, 1),
        now: DateTime(2025, 4, 2),
      );

      expect(status, LoanStatus.overdue);
    });

    test('returns active when end date not passed and balance remains', () {
      final status = calculator.calculate(
        amount: 1000,
        fee: 100,
        paid: 200,
        endDate: DateTime(2025, 4, 10),
        now: DateTime(2025, 4, 2),
      );

      expect(status, LoanStatus.active);
    });
  });
}
