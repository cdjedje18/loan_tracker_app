enum LoanStatus { active, completed, overdue }

extension LoanStatusX on LoanStatus {
  String get dbValue {
    switch (this) {
      case LoanStatus.active:
        return 'ACTIVE';
      case LoanStatus.completed:
        return 'COMPLETED';
      case LoanStatus.overdue:
        return 'OVERDUE';
    }
  }

  static LoanStatus fromDb(String value) {
    switch (value.toUpperCase()) {
      case 'COMPLETED':
        return LoanStatus.completed;
      case 'OVERDUE':
        return LoanStatus.overdue;
      default:
        return LoanStatus.active;
    }
  }
}
