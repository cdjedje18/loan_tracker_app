import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: LoanTrackerApp()));
}

class LoanTrackerApp extends ConsumerStatefulWidget {
  const LoanTrackerApp({super.key});

  @override
  ConsumerState<LoanTrackerApp> createState() => _LoanTrackerAppState();
}

class _LoanTrackerAppState extends ConsumerState<LoanTrackerApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(notificationServiceProvider).initialize();
      await ref.read(loanRepositoryProvider).refreshAllLoanStatuses();
      final loans = await ref.read(loanRepositoryProvider).getLoans();
      await ref.read(notificationServiceProvider).scheduleDueReminders(loans);
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Loan Tracker',
      themeMode: themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const HomeShell(),
    );
  }
}
