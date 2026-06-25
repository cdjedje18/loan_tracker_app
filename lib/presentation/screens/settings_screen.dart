import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            title: const Text('Theme mode'),
            subtitle: Text(mode.name),
            trailing: DropdownButton<ThemeMode>(
              value: mode,
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text('System'),
                ),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                }
              },
            ),
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Refresh loan statuses'),
            subtitle: const Text(
              'Recalculate ACTIVE / COMPLETED / OVERDUE statuses now',
            ),
            trailing: const Icon(Icons.refresh),
            onTap: () async {
              await ref.read(loanRepositoryProvider).refreshAllLoanStatuses();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Loan statuses refreshed')),
                );
              }
            },
          ),
        ),
        Card(
          child: ListTile(
            title: const Text('Reschedule notifications'),
            subtitle: const Text('Due in 7d/3d/1d and overdue reminders'),
            trailing: const Icon(Icons.notifications_active),
            onTap: () async {
              final loans = ref.read(loansProvider).value ?? const [];
              await ref
                  .read(notificationServiceProvider)
                  .scheduleDueReminders(loans);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notifications scheduled')),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}
