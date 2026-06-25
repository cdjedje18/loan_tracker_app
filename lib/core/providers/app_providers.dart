import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/sqlite_client_repository.dart';
import '../../data/repositories/sqlite_loan_repository.dart';
import '../../data/repositories/sqlite_payment_repository.dart';
import '../../domain/entities/client.dart';
import '../../domain/entities/loan.dart';
import '../../domain/entities/payment.dart';
import '../../domain/enums/loan_status.dart';
import '../../domain/repositories/loan_repository.dart';
import '../../domain/services/loan_status_calculator.dart';
import '../../domain/services/notification_service.dart';
import '../../domain/services/report_service.dart';
import '../database/app_database.dart';

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => AppDatabase.instance,
);

final loanStatusCalculatorProvider = Provider<LoanStatusCalculator>(
  (ref) => LoanStatusCalculator(),
);

final clientRepositoryProvider = Provider<SqliteClientRepository>((ref) {
  return SqliteClientRepository(ref.watch(appDatabaseProvider));
});

final loanRepositoryProvider = Provider<SqliteLoanRepository>((ref) {
  return SqliteLoanRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(loanStatusCalculatorProvider),
  );
});

final paymentRepositoryProvider = Provider<SqlitePaymentRepository>((ref) {
  return SqlitePaymentRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(loanStatusCalculatorProvider),
  );
});

final clientsProvider = StreamProvider<List<Client>>((ref) {
  return ref.watch(clientRepositoryProvider).watchClients();
});

final loansProvider = StreamProvider<List<Loan>>((ref) {
  return ref.watch(loanRepositoryProvider).watchLoans();
});

final dashboardStatsProvider = StreamProvider<DashboardStats>((ref) {
  return ref.watch(loanRepositoryProvider).watchDashboardStats();
});

final clientNamesProvider = Provider<Map<int, String>>((ref) {
  final clients = ref.watch(clientsProvider).value ?? const <Client>[];
  return {
    for (final client in clients)
      if (client.id != null) client.id!: client.fullName,
  };
});

final paymentsByLoanProvider = StreamProvider.family<List<Payment>, int>((
  ref,
  loanId,
) {
  return ref.watch(paymentRepositoryProvider).watchPaymentsByLoan(loanId);
});

final selectedLoanStatusProvider = StateProvider<LoanStatus?>((ref) => null);
final loanSortProvider = StateProvider<LoanSortBy>((ref) => LoanSortBy.endDate);
final loanSearchProvider = StateProvider<String>((ref) => '');
final clientSearchProvider = StateProvider<String>((ref) => '');

final filteredClientsProvider = Provider<List<Client>>((ref) {
  final clients = ref.watch(clientsProvider).value ?? const <Client>[];
  final q = ref.watch(clientSearchProvider).trim().toLowerCase();
  if (q.isEmpty) {
    return clients;
  }

  return clients.where((c) {
    return c.fullName.toLowerCase().contains(q) ||
        c.phone.toLowerCase().contains(q) ||
        c.email.toLowerCase().contains(q);
  }).toList();
});

final filteredLoansProvider = Provider<List<Loan>>((ref) {
  final loans = ref.watch(loansProvider).value ?? const <Loan>[];
  final repo = ref.watch(loanRepositoryProvider);

  return repo.applyFilters(
    loans: loans,
    status: ref.watch(selectedLoanStatusProvider),
    sortBy: ref.watch(loanSortProvider),
    query: ref.watch(loanSearchProvider),
  );
});

final notificationsPluginProvider = Provider<FlutterLocalNotificationsPlugin>((
  ref,
) {
  return FlutterLocalNotificationsPlugin();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(notificationsPluginProvider));
});

final reportServiceProvider = Provider<ReportService>((ref) {
  return ReportService();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system);

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((
  ref,
) {
  return ThemeModeNotifier();
});
