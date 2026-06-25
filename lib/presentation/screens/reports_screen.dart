import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../domain/entities/payment.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clients = ref.watch(clientsProvider).value ?? const [];
    final loans = ref.watch(loansProvider).value ?? const [];
    final clientNames = ref.watch(clientNamesProvider);
    final paymentRepo = ref.watch(paymentRepositoryProvider);
    final reportService = ref.watch(reportServiceProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            title: const Text('Client report (PDF)'),
            subtitle: const Text('Export all client profiles'),
            trailing: const Icon(Icons.picture_as_pdf),
            onTap: () => reportService.exportClientsPdf(clients),
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Loan report (PDF)'),
            subtitle: const Text('Export all loan records'),
            trailing: const Icon(Icons.picture_as_pdf),
            onTap: () =>
                reportService.exportLoansPdf(loans, clientNames: clientNames),
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Loan report (Excel)'),
            subtitle: const Text('Export loan data as spreadsheet'),
            trailing: const Icon(Icons.table_view),
            onTap: () =>
                reportService.exportLoansExcel(loans, clientNames: clientNames),
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Payment report (PDF)'),
            subtitle: const Text('Export all payments'),
            trailing: const Icon(Icons.payments),
            onTap: () async {
              final allPayments = <Payment>[];
              for (final loan in loans.where((l) => l.id != null)) {
                final payments = await paymentRepo.getPaymentsByLoan(loan.id!);
                allPayments.addAll(payments);
              }
              await reportService.exportPaymentsPdf(allPayments);
            },
          ),
        ),
      ],
    );
  }
}
