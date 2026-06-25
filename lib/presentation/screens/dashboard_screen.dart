import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../domain/repositories/loan_repository.dart';
import '../widgets/summary_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return statsAsync.when(
      data: (stats) => _DashboardBody(stats: stats),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) =>
          Center(child: Text('Error loading dashboard: $error')),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [scheme.primary, scheme.secondary],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Portfolio Snapshot',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                AppFormatters.currency.format(stats.outstandingBalance),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Outstanding Balance',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _miniStat(
                    'Loaned',
                    AppFormatters.currency.format(stats.totalLoanedAmount),
                  ),
                  const SizedBox(width: 10),
                  _miniStat(
                    'Collected',
                    AppFormatters.currency.format(stats.totalCollectedAmount),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
          childAspectRatio: 1.8,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            SummaryCard(
              title: 'Total Clients',
              value: '${stats.totalClients}',
              icon: Icons.people_alt,
            ),
            SummaryCard(
              title: 'Active Loans',
              value: '${stats.activeLoans}',
              icon: Icons.trending_up,
            ),
            SummaryCard(
              title: 'Completed',
              value: '${stats.completedLoans}',
              icon: Icons.check_circle,
            ),
            SummaryCard(
              title: 'Overdue',
              value: '${stats.overdueLoans}',
              icon: Icons.warning,
            ),
            SummaryCard(
              title: 'Total Loaned',
              value: AppFormatters.currency.format(stats.totalLoanedAmount),
              icon: Icons.payments,
            ),
            SummaryCard(
              title: 'Total Collected',
              value: AppFormatters.currency.format(stats.totalCollectedAmount),
              icon: Icons.savings,
            ),
            SummaryCard(
              title: 'Fee Pending',
              value: AppFormatters.currency.format(stats.pendingFeeAmount),
              icon: Icons.receipt_long,
            ),
            SummaryCard(
              title: 'Outstanding',
              value: AppFormatters.currency.format(stats.outstandingBalance),
              icon: Icons.account_balance_wallet,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: scheme.surface,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.pie_chart_rounded, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Loan Status Overview',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 44,
                      sections: [
                        PieChartSectionData(
                          title: 'Active\n${stats.activeLoans}',
                          value: stats.activeLoans.toDouble(),
                          color: const Color(0xFF0A58CA),
                          radius: 52,
                        ),
                        PieChartSectionData(
                          title: 'Done\n${stats.completedLoans}',
                          value: stats.completedLoans.toDouble(),
                          color: const Color(0xFF1E7E34),
                          radius: 52,
                        ),
                        PieChartSectionData(
                          title: 'Overdue\n${stats.overdueLoans}',
                          value: stats.overdueLoans.toDouble(),
                          color: const Color(0xFFC82333),
                          radius: 52,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withValues(alpha: 0.16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
