import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/loan.dart';
import '../../domain/enums/loan_status.dart';
import '../../domain/repositories/loan_repository.dart';
import '../widgets/loan_status_badge.dart';
import 'loan_detail_screen.dart';

class LoansScreen extends ConsumerWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loansAsync = ref.watch(loansProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by loan ID, client ID, amount or fee',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      ref.read(loanSearchProvider.notifier).state = value,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                icon: const Icon(Icons.add),
                onPressed: () => _openLoanForm(context, ref),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<LoanStatus?>(
                  value: ref.watch(selectedLoanStatusProvider),
                  decoration: const InputDecoration(labelText: 'Filter status'),
                  items: const [
                    DropdownMenuItem<LoanStatus?>(
                      value: null,
                      child: Text('All'),
                    ),
                    DropdownMenuItem(
                      value: LoanStatus.active,
                      child: Text('Active'),
                    ),
                    DropdownMenuItem(
                      value: LoanStatus.completed,
                      child: Text('Completed'),
                    ),
                    DropdownMenuItem(
                      value: LoanStatus.overdue,
                      child: Text('Overdue'),
                    ),
                  ],
                  onChanged: (value) {
                    ref.read(selectedLoanStatusProvider.notifier).state = value;
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<LoanSortBy>(
                  value: ref.watch(loanSortProvider),
                  decoration: const InputDecoration(labelText: 'Sort by'),
                  items: const [
                    DropdownMenuItem(
                      value: LoanSortBy.endDate,
                      child: Text('End date'),
                    ),
                    DropdownMenuItem(
                      value: LoanSortBy.amount,
                      child: Text('Amount'),
                    ),
                    DropdownMenuItem(
                      value: LoanSortBy.createdDate,
                      child: Text('Start date'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(loanSortProvider.notifier).state = value;
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: loansAsync.when(
            data: (_) {
              final loans = ref.watch(filteredLoansProvider);
              if (loans.isEmpty) {
                return const Center(child: Text('No loans found'));
              }

              return ListView.builder(
                itemCount: loans.length,
                itemBuilder: (context, index) {
                  final loan = loans[index];
                  final clientNames = ref.watch(clientNamesProvider);
                  final clientLabel =
                      clientNames[loan.client] ?? 'Client #${loan.client}';
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Loan #${loan.id ?? '-'}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          LoanStatusBadge(status: loan.status),
                        ],
                      ),
                      subtitle: Text(
                        '$clientLabel\nAmount ${AppFormatters.currency.format(loan.amount)} • Fee ${AppFormatters.currency.format(loan.fee)}\nEnd ${AppFormatters.date.format(loan.endDate)}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) async {
                          if (value == 'edit') {
                            _openLoanForm(context, ref, existing: loan);
                          }
                          if (value == 'delete' && loan.id != null) {
                            await ref
                                .read(loanRepositoryProvider)
                                .deleteLoan(loan.id!);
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
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LoanDetailScreen(loanId: loan.id!),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('Error: $error')),
          ),
        ),
      ],
    );
  }

  Future<void> _openLoanForm(
    BuildContext context,
    WidgetRef ref, {
    Loan? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => LoanFormSheet(existing: existing),
    );
  }
}

class LoanFormSheet extends ConsumerStatefulWidget {
  const LoanFormSheet({super.key, this.existing});

  final Loan? existing;

  @override
  ConsumerState<LoanFormSheet> createState() => _LoanFormSheetState();
}

class _LoanFormSheetState extends ConsumerState<LoanFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _feeController;
  DateTime? _startDate;
  DateTime? _endDate;
  int? _selectedClientId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amountController = TextEditingController(
      text: existing?.amount.toStringAsFixed(2) ?? '',
    );
    _feeController = TextEditingController(
      text: existing?.fee.toStringAsFixed(2) ?? '',
    );
    _startDate = existing?.startDate;
    _endDate = existing?.endDate;
    _selectedClientId = existing?.client;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final clients = ref.watch(clientsProvider).value ?? const [];

    return Padding(
      padding: EdgeInsets.only(bottom: bottom, left: 16, right: 16, top: 16),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              widget.existing == null ? 'Create Loan' : 'Edit Loan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _selectedClientId,
              decoration: const InputDecoration(labelText: 'Client'),
              items: clients
                  .where((c) => c.id != null)
                  .map(
                    (c) => DropdownMenuItem<int>(
                      value: c.id!,
                      child: Text('${c.fullName} (#${c.id})'),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedClientId = value),
              validator: (value) => value == null ? 'Client is required' : null,
            ),
            const SizedBox(height: 10),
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
            TextFormField(
              controller: _feeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Fee'),
              validator: (value) {
                final fee = double.tryParse((value ?? '').trim());
                if (fee == null || fee < 0) {
                  return 'Enter a valid fee';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDate: _startDate ?? DateTime.now(),
                      );
                      if (date != null) {
                        setState(() => _startDate = date);
                      }
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _startDate == null
                          ? 'Start date'
                          : AppFormatters.date.format(_startDate!),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDate:
                            _endDate ??
                            DateTime.now().add(const Duration(days: 30)),
                      );
                      if (date != null) {
                        setState(() => _endDate = date);
                      }
                    },
                    icon: const Icon(Icons.event),
                    label: Text(
                      _endDate == null
                          ? 'End date'
                          : AppFormatters.date.format(_endDate!),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) {
                  return;
                }
                if (clients.where((c) => c.id != null).isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Create a client before creating a loan'),
                    ),
                  );
                  return;
                }
                if (_startDate == null || _endDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Start date and end date are required'),
                    ),
                  );
                  return;
                }
                if (!_endDate!.isAfter(_startDate!)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('End date must be after start date'),
                    ),
                  );
                  return;
                }

                final loan = Loan(
                  id: widget.existing?.id,
                  client: _selectedClientId!,
                  amount: double.parse(_amountController.text.trim()),
                  fee: double.parse(_feeController.text.trim()),
                  startDate: _startDate!,
                  endDate: _endDate!,
                  status: widget.existing?.status ?? LoanStatus.active,
                );

                if (widget.existing == null) {
                  await ref.read(loanRepositoryProvider).createLoan(loan);
                } else {
                  await ref.read(loanRepositoryProvider).updateLoan(loan);
                }

                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text('Save Loan'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
