import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/payment.dart';
import '../widgets/loan_status_badge.dart';

class LoanDetailScreen extends ConsumerWidget {
  const LoanDetailScreen({super.key, required this.loanId});

  final int loanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loans = ref.watch(loansProvider).value ?? const [];
    final index = loans.indexWhere((l) => l.id == loanId);
    if (index < 0) {
      return Scaffold(
        appBar: AppBar(title: Text('Loan #$loanId')),
        body: const Center(child: Text('Loan not found')),
      );
    }

    final loan = loans[index];
    final clientNames = ref.watch(clientNamesProvider);
    final clientLabel = clientNames[loan.client] ?? 'Client #${loan.client}';
    final totalDue = loan.amount + loan.fee;
    final paymentsAsync = ref.watch(paymentsByLoanProvider(loanId));

    return Scaffold(
      appBar: AppBar(title: Text('Loan #$loanId')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog<void>(
            context: context,
            builder: (_) => _PaymentDialog(loanId: loanId, maxTotal: totalDue),
          );
        },
        icon: const Icon(Icons.add_card),
        label: const Text('Add Payment'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Client: $clientLabel'),
                  Text('Amount: ${AppFormatters.currency.format(loan.amount)}'),
                  Text('Fee: ${AppFormatters.currency.format(loan.fee)}'),
                  Text('Total Due: ${AppFormatters.currency.format(totalDue)}'),
                  Text('Start: ${AppFormatters.date.format(loan.startDate)}'),
                  Text('End: ${AppFormatters.date.format(loan.endDate)}'),
                  const SizedBox(height: 8),
                  LoanStatusBadge(status: loan.status),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Payment History',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          paymentsAsync.when(
            data: (payments) {
              if (payments.isEmpty) {
                return const Text('No payments yet');
              }

              final paid = payments.fold<double>(
                0,
                (sum, item) => sum + item.amount,
              );
              final remaining = (totalDue - paid).clamp(0, totalDue).toDouble();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Paid: ${AppFormatters.currency.format(paid)} • Remaining: ${AppFormatters.currency.format(remaining)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  ...payments.map(
                    (payment) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.timeline),
                        title: Text(
                          AppFormatters.currency.format(payment.amount),
                        ),
                        subtitle: Text(AppFormatters.date.format(payment.date)),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              showDialog<void>(
                                context: context,
                                builder: (_) => _PaymentDialog(
                                  loanId: loanId,
                                  maxTotal: totalDue,
                                  existing: payment,
                                ),
                              );
                            }
                            if (value == 'delete' && payment.id != null) {
                              await ref
                                  .read(paymentRepositoryProvider)
                                  .deletePayment(payment.id!, loanId);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stack) => Text('Error: $error'),
          ),
        ],
      ),
    );
  }
}

class _PaymentDialog extends ConsumerStatefulWidget {
  const _PaymentDialog({
    required this.loanId,
    required this.maxTotal,
    this.existing,
  });

  final int loanId;
  final double maxTotal;
  final Payment? existing;

  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.existing?.amount.toStringAsFixed(2) ?? '',
    );
    _date = widget.existing?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Payment' : 'Edit Payment'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Amount'),
                validator: (value) {
                  final amount = double.tryParse((value ?? '').trim());
                  if (amount == null || amount <= 0) {
                    return 'Amount must be greater than zero';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    initialDate: _date,
                  );
                  if (date != null) {
                    setState(() => _date = date);
                  }
                },
                icon: const Icon(Icons.calendar_today),
                label: Text(AppFormatters.date.format(_date)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) {
              return;
            }

            final payment = Payment(
              id: widget.existing?.id,
              loan: widget.loanId,
              amount: double.parse(_amountController.text.trim()),
              date: _date,
            );

            if (widget.existing == null) {
              await ref.read(paymentRepositoryProvider).createPayment(payment);
            } else {
              await ref.read(paymentRepositoryProvider).updatePayment(payment);
            }

            if (context.mounted) {
              Navigator.pop(context);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
